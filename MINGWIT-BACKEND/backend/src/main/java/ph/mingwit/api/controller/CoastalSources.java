package ph.mingwit.api.controller;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import java.io.IOException;
import java.net.URI;
import java.time.*;
import java.time.format.DateTimeFormatter;
import java.util.*;
import java.util.regex.Pattern;
import java.util.stream.Stream;
import org.apache.pdfbox.Loader;
import org.apache.pdfbox.text.PDFTextStripper;
import org.jsoup.Jsoup;
import org.jsoup.nodes.Element;
import org.slf4j.LoggerFactory;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;
import ph.mingwit.api.model.Bulletin;

/** Source notices only. Never infer a closure or send a push from a keyword match. */
@Component
public class CoastalSources {
  static final String BFAR = "https://region8.bfar.da.gov.ph/shellfish-bulletin/";
  static final String HAB = "https://habhub.philhabs.net/";
  static final ZoneId MANILA = ZoneId.of("Asia/Manila");
  static final DateTimeFormatter DAY = DateTimeFormatter.ofPattern("d MMMM uuuu", Locale.ENGLISH);
  static final DateTimeFormatter SAMPLE = DateTimeFormatter.ofPattern("MMM dd, uuuu", Locale.ENGLISH);
  static final Pattern PDF = Pattern.compile("'(https://[^']+\\.pdf)'", Pattern.CASE_INSENSITIVE);
  private final ObjectMapper json;
  private volatile List<Bulletin.View> bfar = List.of(), hab = List.of();

  CoastalSources(ObjectMapper json) { this.json = json; }

  @Scheduled(initialDelay = 15000, fixedDelay = 21600000)
  void refresh() {
    try { bfar = readBfar(); }
    catch (Exception e) { LoggerFactory.getLogger(getClass()).warn("BFAR refresh failed", e); }
    try { hab = readHab(); }
    catch (Exception e) { LoggerFactory.getLogger(getClass()).warn("HABHub refresh failed", e); }
  }

Stream<Bulletin.View> officialNotices() {
  return bfar.stream().filter(v -> recent(v.sourceDate()));
}

Stream<Bulletin.View> monitoringUpdates() {
  return hab.stream().filter(v -> recent(v.sourceDate()));
}

  static boolean recent(LocalDate date) {
    LocalDate today = LocalDate.now(MANILA);
    return !date.isAfter(today) && !date.isBefore(today.minusDays(30));
  }

  byte[] fetch(String url, int limit) throws IOException {
    var response = Jsoup.connect(url).userAgent("Mingwit-Coastal-Watch/1.0").timeout(15000)
        .followRedirects(false).ignoreContentType(true).maxBodySize(limit + 1).execute();
    byte[] bytes = response.bodyAsBytes();
    if (response.statusCode() != 200 || bytes.length > limit) throw new IOException("Invalid source response");
    return bytes;
  }

  private List<Bulletin.View> readBfar() throws IOException {
    var html = Jsoup.parse(new String(fetch(BFAR, 2_000_000), java.nio.charset.StandardCharsets.UTF_8));
    LocalDate newest = null;
    String source = null;
    for (Element row : html.select("tr")) {
      var cells = row.select("td");
      if (cells.size() != 2) continue;
      var button = cells.get(0).selectFirst("button[onclick]");
      if (button == null) continue;
      var link = PDF.matcher(button.attr("onclick"));
      if (!link.find()) continue;
      var uri = URI.create(link.group(1));
      if (!"region8.bfar.da.gov.ph".equals(uri.getHost()) || uri.getRawUserInfo() != null) continue;
      LocalDate day;
      try { day = LocalDate.parse(cells.get(1).text(), DAY); }
      catch (java.time.format.DateTimeParseException ex) { continue; }
      if (recent(day) && (newest == null || day.isAfter(newest))) {
        newest = day;
        source = uri.toString();
      }
    }
    if (source == null) return List.of();
    try (var doc = Loader.loadPDF(fetch(source, 8_000_000))) {
      var reader = new PDFTextStripper();
      reader.setEndPage(1);
      String text = reader.getText(doc).replaceAll("\\s+", " ");
      var location = NewsFeed.LOCAL.matcher(text);
      if (!location.find() || !text.toLowerCase(Locale.ROOT).contains("shellfish")) return List.of();
      return List.of(notice(source, location.group(), "BFAR · Shellfish bulletin",
          "The official bulletin mentions this area. Read the dated bulletin for its exact locations and instructions.",
          source, newest));
    }
  }

  private List<Bulletin.View> readHab() throws IOException {
    var stations = json.readTree(fetch(HAB + "api/station/", 2_000_000));
    var risks = json.readTree(fetch(HAB + "api/habrisk/", 4_000_000));
    if (!stations.isArray() || !risks.isArray()) throw new IOException("Unexpected HABHub response");
    Map<Integer,String> local = new HashMap<>();
    for (var station : stations) {
      String bay = station.path("embayment").asText("");
      if (NewsFeed.LOCAL.matcher(bay).find() && station.path("id").isIntegralNumber())
        local.put(station.get("id").asInt(), bay);
    }
    Map<Integer,Bulletin.View> latest = new HashMap<>();
    for (JsonNode risk : risks) {
      int station = risk.path("station_name").asInt(-1);
      if (!local.containsKey(station) || !risk.path("hab_risk_level").isIntegralNumber()) continue;
      String timestamp = risk.path("date_time").asText("");
      LocalDate date;
      try { date = LocalDate.parse(timestamp.split(";", 2)[0].trim(), SAMPLE); }
      catch (java.time.format.DateTimeParseException ex) { continue; }
      if (!recent(date) || latest.containsKey(station) && !date.isAfter(latest.get(station).sourceDate())) continue;
      latest.put(station, notice("hab:" + station, local.get(station), "HABHub · Monitoring update",
          "HABHub has a dated HAB risk observation for this station. This is monitoring data, not a shellfish closure.",
          HAB, date));
    }
    return List.copyOf(latest.values());
  }

  private Bulletin.View notice(String key, String area, String title, String body, String url, LocalDate date) {
    long id = -1L - Integer.toUnsignedLong(key.hashCode());
    return new Bulletin.View(id, area, title, body, url, date, date.atStartOfDay(MANILA).toInstant(), null);
  }
}
