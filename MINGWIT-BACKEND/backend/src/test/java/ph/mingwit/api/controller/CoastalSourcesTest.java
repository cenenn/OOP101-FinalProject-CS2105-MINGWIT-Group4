package ph.mingwit.api.controller;

import static org.assertj.core.api.Assertions.assertThat;
import com.fasterxml.jackson.databind.ObjectMapper;
import java.io.ByteArrayOutputStream;
import java.nio.charset.StandardCharsets;
import java.time.LocalDate;
import java.util.Map;
import org.apache.pdfbox.pdmodel.*;
import org.apache.pdfbox.pdmodel.font.*;
import org.junit.jupiter.api.Test;

class CoastalSourcesTest {
  @Test void importsDatedLocalNoticesOnly() throws Exception {
    var today = LocalDate.now(CoastalSources.MANILA);
    String pdf = "https://region8.bfar.da.gov.ph/sample.pdf";
    var out = new ByteArrayOutputStream();
    try (var doc = new PDDocument()) {
      var page = new PDPage();
      doc.addPage(page);
      try (var content = new PDPageContentStream(doc, page)) {
        content.beginText();
        content.setFont(new PDType1Font(Standard14Fonts.FontName.HELVETICA), 12);
        content.newLineAtOffset(40, 700);
        content.showText("Shellfish Bulletin: Balayan Bay");
        content.endText();
      }
      doc.save(out);
    }
    var pages = Map.of(CoastalSources.BFAR, "<table><tr><td><button onclick=\"show_preview('" + pdf
        + "')\">1</button></td><td>" + today.format(CoastalSources.DAY) + "</td></tr></table>",
        CoastalSources.HAB + "api/station/", """
          [{"id":1,"embayment":"Balayan Bay"},{"id":2,"embayment":"Bolinao"}]
          """, CoastalSources.HAB + "api/habrisk/", """
          [{"station_name":1,"hab_risk_level":1,"date_time":"%s; 08:00:AM"},
           {"station_name":2,"hab_risk_level":1,"date_time":"%s; 08:00:AM"}]
          """.formatted(today.format(CoastalSources.SAMPLE), today.format(CoastalSources.SAMPLE)));
    var service = new CoastalSources(new ObjectMapper()) {
      @Override byte[] fetch(String url, int limit) {
        return pdf.equals(url) ? out.toByteArray() : pages.get(url).getBytes(StandardCharsets.UTF_8);
      }
    };
    service.refresh();
    service.refresh();
var official = service.officialNotices().toList();
var monitoring = service.monitoringUpdates().toList();

assertThat(official).hasSize(1);
assertThat(official).allMatch(n -> n.area().equals("Balayan Bay"));
assertThat(official).extracting(n -> n.source()).containsExactly(pdf);

assertThat(monitoring).hasSize(1);
assertThat(monitoring).allMatch(n -> n.area().equals("Balayan Bay"));
assertThat(monitoring).extracting(n -> n.source()).containsExactly(CoastalSources.HAB);

}

  @Test void newsRequiresTrustedPublisherAndCoastalRelevance() {
    assertThat(NewsFeed.trustedNews("https://newsinfo.inquirer.net/story")).isTrue();
    assertThat(NewsFeed.trustedNews("https://inquirer.net.example.com/story")).isFalse();
    assertThat(NewsFeed.relevant("Nasugbu oil spill")).isTrue();
    assertThat(NewsFeed.relevant("San Juan, La Union coastal cleanup")).isFalse();
    assertThat(NewsFeed.relevant("San Juan, Batangas coastal cleanup")).isTrue();
    assertThat(NewsFeed.relevant("Nasugbu sports results")).isFalse();
  }
}
