package ph.mingwit.api.model;

import ph.mingwit.api.service.ReportService;
import ph.mingwit.api.model.hazards.Hazard;

import static org.assertj.core.api.Assertions.assertThat;

import java.time.Instant;
import java.util.UUID;
import org.junit.jupiter.api.Test;

class ReportModelTest {
  private final Instant observedAt = Instant.parse("2025-02-10T00:00:00Z");

  private CoastalReport urgentReport(Hazard category) {
    var submission = new ReportService.Submission(
        UUID.randomUUID(), category, "Mabini", 13.7576, 120.927,
        "Practice observation", observedAt, true, null);
    return new CoastalReport(submission, 1L, observedAt);
  }

  @Test
  void anUrgentReportStillNeedsAReview() {
    var report = urgentReport(Hazard.RED_TIDE);

    assertThat(report.view().priority()).isTrue();
    assertThat(report.view().status()).isEqualTo(CoastalReport.Status.PENDING_REVIEW);

    var decision = new ReportService.Decision(
        CoastalReport.Status.REVIEWED, "Photo examined", null, null, null, 0);
    report.review(decision, 2L, observedAt.plusSeconds(60));

    assertThat(report.view().status()).isEqualTo(CoastalReport.Status.REVIEWED);
  }

  @Test
  void eachReportReturnsThePromptForItsHazard() {
    assertThat(urgentReport(Hazard.RED_TIDE).view().prompt())
        .isEqualTo("Describe the water color and patch extent.");
    assertThat(urgentReport(Hazard.OIL_SPILL).view().prompt())
        .isEqualTo("Describe the visible sheen and its extent.");
  }
}
