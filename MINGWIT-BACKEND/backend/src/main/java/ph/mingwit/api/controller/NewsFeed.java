package ph.mingwit.api.controller;

import com.fasterxml.jackson.databind.JsonNode;

import java.net.URI;
import java.time.Instant;
import java.time.ZonedDateTime;
import java.time.format.DateTimeFormatter;
import java.util.List;
import java.util.regex.Pattern;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.client.RestClient;
import ph.mingwit.api.repository.Articles;
import ph.mingwit.api.model.Article;

@RestController
public class NewsFeed {
  final Articles repo;
  final String key;
  final RestClient client;
  volatile Instant checked;
  volatile String state = "WAITING";
  // Ambiguous municipal names (e.g. San Juan) need a province mention.
  static final Pattern LOCAL = Pattern.compile(
  "\\b(Batangas|Batangas City|Balayan Bay|Taal Lake|Verde Island Passage|"
  + "Mabini|Anilao|Tingloy|Bauan|San Juan|Lobo|Lian|"
  + "Nasugbu|Calatagan|Balayan|Calaca|Lemery|Taal|"
  + "San Luis|San Pascual)\\b",
  Pattern.CASE_INSENSITIVE);
  static final Pattern HAZARD =
  Pattern.compile(
  "\\b(red tide|algal bloom|oil spill|fish kill|coastal erosion|water pollution|illegal"
  + " fishing|polusyon|tagas ng langis|mangrove|rehabilitation|coastal cleanup|"
  + "conservation|marine protected area|fisherfolk|fishers|fisherman|fishermen|fishing ban|coastal management|"
  + "BFAR|DENR|environmental monitoring|fisheries|shellfish|aquaculture|mangingisda|pangingisda|coral reefs?)\\b",
  Pattern.CASE_INSENSITIVE);

  private static final Pattern NEWS_LOCATION = Pattern.compile(
      "\\b(Batangas|Nasugbu|Calatagan|Tingloy|Taal Lake|Lake Taal|Balayan Bay|Verde Island Passage|Isla Verde|Bauan)\\b",
      Pattern.CASE_INSENSITIVE);
  public static boolean relevant(String text) {
    return NEWS_LOCATION.matcher(text).find() && HAZARD.matcher(text).find();
  }

  static final String QUERY =
  "(Batangas OR \"Batangas City\" OR Mabini OR Tingloy OR Bauan OR \"San Juan\" "
  + "OR Lobo OR Lian OR Nasugbu OR Calatagan OR Balayan OR Calaca OR Lemery "
  + "OR Taal OR \"San Luis\" OR \"San Pascual\" OR \"Balayan Bay\" "
  + "OR \"Taal Lake\" OR \"Verde Island Passage\") "
  + "AND (\"red tide\" OR \"algal bloom\" OR \"oil spill\" OR \"fish kill\" "
  + "OR \"coastal erosion\" OR \"water pollution\" OR "
  + "\"illegal fishing\" OR polusyon)";

  record Item(String title, String url, String publisher, Instant publishedAt,
              String imageUrl, String coverage, boolean batangasMatched) {}

  static String imageUrl(JsonNode article) {
    String value = article.path("urlToImage").asText("").trim();
    if (value.isEmpty() || value.length() > 2048) return null;
    try {
      URI image = URI.create(value);
      return "https".equalsIgnoreCase(image.getScheme()) && image.getHost() != null
          && image.getUserInfo() == null ? value : null;
    } catch (IllegalArgumentException ignored) {
      return null;
    }
  }

  record Feed(String state, Instant checkedAt, List<Item> articles) {}

  static boolean trustedNews(String url) {
    try {
      var uri = URI.create(url);
      var host = uri.getHost();
      return "https".equals(uri.getScheme()) && host != null && uri.getUserInfo() == null
          && (
            host.equals("inquirer.net") || 
            host.endsWith(".inquirer.net") ||
            host.equals("pna.gov.ph") || 
            host.equals("www.pna.gov.ph") ||
            host.equals("bfar.da.gov.ph") || host.endsWith(".bfar.da.gov.ph") ||
            host.equals("tribune.net.ph") ||
            host.equals("www.tribune.net.ph") ||
            host.equals("ptvnews.ph") ||
            host.equals("www.ptvnews.ph") ||
            host.equals("portal.batangas.gov.ph")
          );

    } catch (IllegalArgumentException e) {
      return false;
    }
  }

  NewsFeed(Articles repo, @Value("${NEWS_API_KEY:}") String key) {
    this.repo = repo;
    this.key = key;
    var factory = new org.springframework.http.client.SimpleClientHttpRequestFactory();
    factory.setConnectTimeout(10000);
    factory.setReadTimeout(15000);
    client = RestClient.builder().requestFactory(factory).baseUrl("https://newsapi.org").build();
  }

  @Scheduled(initialDelay = 3000, fixedDelay = 21600000)
  void refresh() {
    boolean available = refreshPublisher("https://www.bfar.da.gov.ph/?s=Batangas&feed=rss2", "DA-BFAR");
    available |= refreshPublisher("https://newsinfo.inquirer.net/tag/batangas/feed", "INQUIRER.net");
    if (!key.isBlank()) available |= refreshAggregator();
    checked = Instant.now();
    state = available ? "READY" : "UNAVAILABLE";
  }

  private boolean refreshAggregator() {
    try {
      var res =
          client
              .get()
              .uri(
                  b ->
                      b.path("/v2/everything")
                          .queryParam("q", "{q}")
                          .queryParam("searchIn", "title,description")
                          .queryParam("domains", "inquirer.net, pna.gov.ph, tribune.net.ph, ptvnews.ph")
                          .queryParam("sortBy", "publishedAt")
                          .queryParam("pageSize", 60)
                          .build(QUERY))
              .header("X-Api-Key", key)
              .retrieve()
              .body(JsonNode.class);
      if (res == null || !res.path("articles").isArray()) throw new IllegalStateException();
      for (var n : res.path("articles")) {
        String t = n.path("title").asText(""),
            u = n.path("url").asText(""),
            p = n.path("source").path("name").asText("");
        if (!relevant(t + " " + n.path("description").asText(""))
            || t.isBlank()
            || t.length() > 1024
            || u.length() > 2000
            || p.isBlank()
            || p.length() > 255) continue;
        try {
          if (trustedNews(u)) {
            repo.save(new Article(t, u, p, Instant.parse(n.path("publishedAt").asText()), imageUrl(n)));
          }
        } catch (java.time.format.DateTimeParseException | IllegalArgumentException ignored) {
        }
      }
      return true;
    } catch (Exception e) {
      return false;
    }
  }

  private boolean refreshPublisher(String feedUrl, String publisher) {
    try {
      var response = org.jsoup.Jsoup.connect(feedUrl)
          .timeout(15000).maxBodySize(2_000_000).followRedirects(true).ignoreContentType(true).execute();
      var feed = org.jsoup.Jsoup.parse(response.body(), "", org.jsoup.parser.Parser.xmlParser());
      if (response.statusCode() != 200 || feed.selectFirst("rss > channel") == null)
        throw new IllegalStateException("Invalid publisher feed");
      for (var item : feed.select("channel > item")) {
        String title = item.select("title").text(), url = item.select("link").text();
        var summary = org.jsoup.Jsoup.parse(item.select("description").text());
        if (title.isBlank() || title.length() > 1024 || url.length() > 2000
            || !trustedNews(url) || !relevant(title + " " + summary.text() + " "
                + org.jsoup.Jsoup.parse(item.getElementsByTag("content:encoded").text()).text())) continue;
        var photo = summary.selectFirst("img[src]");
        String image = photo == null ? null : photo.attr("src");
        for (var media : item.getElementsByTag("media:content")) {
          if ("image".equals(media.attr("medium")) && media.hasAttr("url")) {
            image = media.attr("url");
            break;
          }
        }
        if (image != null && (!image.startsWith("https://") || image.length() > 2048)) image = null;
        try {
          var date = ZonedDateTime.parse(item.select("pubDate").text(), DateTimeFormatter.RFC_1123_DATE_TIME);
          repo.save(new Article(title, url, publisher, date.toInstant(), image));
        } catch (java.time.format.DateTimeParseException ignored) {}
      }
      return true;
    } catch (Exception ex) {
      org.slf4j.LoggerFactory.getLogger(getClass()).warn("Feed unavailable: {}", publisher, ex);
      return false;
    }
  }

  @GetMapping("/api/news")
  Feed list() {
    return new Feed(
        state,
        checked,
        repo.findTop60ByOrderByPublishedAtDesc().stream()
            .filter(a -> trustedNews(a.getUrl()))
            .filter(a -> a.isBatangasMatched() || relevant(a.getTitle()))
            // The feed requires a Batangas mention, not a verified incident location.
            .map(a -> new Item(a.getTitle(), a.getUrl(), a.getPublisher(), a.getPublishedAt(),
                a.getImageUrl(), "Batangas", true))
            .toList());
  }
}
