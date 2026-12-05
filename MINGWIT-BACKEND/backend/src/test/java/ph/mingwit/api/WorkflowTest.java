package ph.mingwit.api;

import ph.mingwit.api.controller.NewsFeed;
import ph.mingwit.api.util.Coast;
import ph.mingwit.api.model.hazards.Hazard;


import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.*;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.*;

import com.fasterxml.jackson.databind.*;
import java.time.*;
import java.util.*;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.*;
import org.springframework.test.web.servlet.request.*;

@SpringBootTest(
    properties = {
      "spring.datasource.url=jdbc:h2:mem:mingwit;MODE=MySQL;DB_CLOSE_DELAY=-1",
      "spring.datasource.username=sa",
      "spring.datasource.password=",
      "spring.jpa.hibernate.ddl-auto=create-drop",
      "MINGWIT_ADMIN_EMAIL=review@test.invalid",
      "MINGWIT_ADMIN_PASSWORD=review-fixture-only"
    })
@AutoConfigureMockMvc
class WorkflowTest {
  @Autowired MockMvc api;
  @Autowired ObjectMapper json;
  @Autowired org.springframework.jdbc.core.JdbcTemplate jdbc;

  @Test
  void sessionValidationRejectsMissingInvalidExpiredAndRevokedTokens() throws Exception {
    call(get("/api/auth/session"), null, null).andExpect(status().isUnauthorized());
    call(get("/api/auth/session"), "invalid-token", null).andExpect(status().isUnauthorized());
    String token = user();
    var profile = read(call(get("/api/auth/session"), token, null), 200);
    assertThat(profile.get("role").asText()).isEqualTo("COMMUNITY");
    assertThat(profile.has("token")).isFalse();
    jdbc.update("update login_session set expires=? where digest=?",
        java.sql.Timestamp.from(Instant.now().minusSeconds(1)),
        ph.mingwit.api.config.Access.digest(token));
    call(get("/api/auth/session"), token, null).andExpect(status().isUnauthorized());
    String fresh = user();
    call(post("/api/auth/logout"), fresh, null).andExpect(status().isOk());
    call(get("/api/auth/session"), fresh, null).andExpect(status().isUnauthorized());
  }

  ResultActions call(MockHttpServletRequestBuilder req, String token, Object body)
      throws Exception {
    if (token != null) req.header("Authorization", "Bearer " + token);
    if (body != null)
      req.contentType(MediaType.APPLICATION_JSON).content(json.writeValueAsBytes(body));
    return api.perform(req);
  }

  JsonNode read(ResultActions r, int code) throws Exception {
    return json.readTree(
        r.andExpect(status().is(code)).andReturn().getResponse().getContentAsByteArray());
  }

  String user() throws Exception {
    return read(
            call(
                post("/api/auth/register"),
                null,
                Map.of(
                    "email",
                    UUID.randomUUID() + "@test.invalid",
                    "password",
                    "fisher-fixture-only")),
            201)
        .get("token")
        .asText();
  }

  String reviewer() throws Exception {
    return read(
            call(
                post("/api/auth/login"),
                null,
                Map.of("email", "review@test.invalid", "password", "review-fixture-only")),
            200)
        .get("token")
        .asText();
  }

  Map<String, Object> sample(String town, Instant time, boolean urgent) {
    var center = Coast.towns.get(town);
    var r = new HashMap<String, Object>();
    r.put("id", UUID.randomUUID());
    r.put("hazard", "RED_TIDE");
    r.put("area", town);
    r.put("lat", center.lat());
    r.put("lon", center.lon());
    r.put("description", "Classroom fixture");
    r.put("urgent", urgent);
    r.put("observedAt", time);
    return r;
  }

  @Test
  void reportReviewEvidenceAndAccess() throws Exception {
    String a = user(), admin = reviewer();
    var body = sample("Mabini", Instant.now(), true);
    call(get("/api/map"), null, null).andExpect(status().isUnauthorized());
    call(get("/api/admin/reports"), a, null).andExpect(status().isForbidden());
    call(
            post("/api/auth/register"),
            null,
            Map.of("email", "x@test.invalid", "password", "fixture-only-test", "role", "ADMIN"))
        .andExpect(status().isBadRequest());
    var r = read(call(post("/api/reports"), a, body), 201);
    String id = r.get("id").asText();
    assertThat(r.get("priority").asBoolean()).isTrue();
    assertThat(r.get("status").asText()).isEqualTo("PENDING_REVIEW");
    read(call(post("/api/reports"), a, body), 201);
    assertThat(read(call(get("/api/reports/mine"), a, null), 200).size()).isOne();
    assertThat(read(call(get("/api/map"), a, null), 200).toString()).doesNotContain(id);
    String path = "/api/admin/reports/" + id;
    var decision = new HashMap<String, Object>();
    decision.put("version", 0);
    decision.put("note", "Compare to bulletin fixture");
    decision.put("status", "OFFICIAL_SOURCE");
    call(patch(path), admin, decision).andExpect(status().isBadRequest());
    decision.put("source", "https://www.bfar.da.gov.ph/bulletins/");
    decision.put("sourceDate", "2025-01-01");
    decision.put("dissolvedOxygen", 4.2);
    read(call(patch(path), admin, decision), 200);
    assertThat(read(call(get("/api/map"), a, null), 200).toString()).contains(id, "4.2");
    call(patch(path), admin, decision).andExpect(status().isConflict());
    call(post("/api/auth/logout"), a, null).andExpect(status().isOk());
    call(get("/api/map"), a, null).andExpect(status().isUnauthorized());
  }

  @Test
  void independentReportsInTimeAndDistanceWindow() throws Exception {
    String a = user(), b = user();
    Instant now = Instant.now().minusSeconds(3);
    assertThat(
            read(call(post("/api/reports"), a, sample("Bauan", now, false)), 201)
                .get("priority")
                .asBoolean())
        .isFalse();
    assertThat(
            read(call(post("/api/reports"), a, sample("Bauan", now, false)), 201)
                .get("priority")
                .asBoolean())
        .isFalse();
    assertThat(
            read(
                    call(post("/api/reports"), b, sample("Bauan", now.minusSeconds(86401), false)),
                    201)
                .get("priority")
                .asBoolean())
        .isFalse();
    var far = sample("Bauan", now, false);
    far.put("lon", 121.09);
    assertThat(read(call(post("/api/reports"), b, far), 201).get("priority").asBoolean()).isFalse();
    assertThat(
            read(
                    call(post("/api/reports"), b, sample("Bauan", now.minusSeconds(86400), false)),
                    201)
                .get("priority")
                .asBoolean())
        .isTrue();
  }

  @Test
  void photoAndAdvisory() throws Exception {
    String a = user(), b = user(), admin = reviewer();
    var submit = sample("Tingloy", Instant.now(), false);
    var out = new java.io.ByteArrayOutputStream();
    javax.imageio.ImageIO.write(new java.awt.image.BufferedImage(10, 10, 1), "png", out);
    submit.put("photo", Base64.getEncoder().encodeToString(out.toByteArray()));
    var id = read(call(post("/api/reports"), a, submit), 201).get("id").asText();
    call(get("/api/reports/" + id + "/photo"), b, null).andExpect(status().isForbidden());
    call(get("/api/reports/" + id + "/photo"), admin, null)
        .andExpect(content().contentType("image/jpeg"));
    var bulletin =
        Map.of(
            "area",
            "Tingloy",
            "title",
            "Practice",
            "body",
            "Classroom fixture",
            "source",
            "https://www.bfar.da.gov.ph/bulletins/",
            "sourceDate",
            "2025-03-01");
    call(post("/api/admin/advisories"), b, bulletin).andExpect(status().isForbidden());
    var bid = read(call(post("/api/admin/advisories"), admin, bulletin), 201).get("id").asLong();
    var withdrawn =
        read(call(post("/api/admin/advisories/" + bid + "/withdraw"), admin, null), 200);
    assertThat(withdrawn.get("withdrawnAt").isTextual()).isTrue();
  }

  @Test
  void newsFilterAndDifferentHazardPrompts() {
    assertThat(NewsFeed.relevant("Batangas oil spill observation")).isTrue();
    assertThat(NewsFeed.relevant("Manila oil spill")).isFalse();
    assertThat(NewsFeed.relevant("Batangas school fair")).isFalse();
    assertThat(Hazard.RED_TIDE.guidance().observationPrompt())
        .isNotEqualTo(Hazard.OIL_SPILL.guidance().observationPrompt());
  }
}
