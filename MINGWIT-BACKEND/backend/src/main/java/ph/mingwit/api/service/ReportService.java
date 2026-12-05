package ph.mingwit.api.service;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;
import jakarta.validation.constraints.NotNull;
import java.time.Instant;
import java.time.LocalDate;
import java.time.Duration;
import java.util.UUID;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.transaction.annotation.Isolation;
import org.springframework.web.server.ResponseStatusException;
import ph.mingwit.api.repository.Areas;
import ph.mingwit.api.repository.Photos;
import ph.mingwit.api.repository.ReportRepository;
import ph.mingwit.api.model.Account;
import ph.mingwit.api.model.CoastalReport;
import ph.mingwit.api.model.EvidencePhoto;
import ph.mingwit.api.util.Coast;
import ph.mingwit.api.model.hazards.Hazard;

@Service
public class ReportService {
  private static final Duration REVIEW_WINDOW = Duration.ofHours(24);

  public record Submission(
      @NotNull UUID id,
      @NotNull Hazard hazard,
      @NotBlank String area,
      @NotNull Double lat,
      @NotNull Double lon,
      @NotBlank @Size(max = 1200) String description,
      @NotNull Instant observedAt,
      boolean urgent,
      @Size(max = 2800000) String photo) {
    public Submission {
      // Match database precision at both inclusive ends of the 24-hour window.
      if (observedAt != null)
        observedAt = observedAt.truncatedTo(java.time.temporal.ChronoUnit.MICROS);
    }
  }

  public record Decision(
      @NotNull CoastalReport.Status status,
      @NotBlank @Size(max = 750) String note,
      @Size(max = 1300) String source,
      LocalDate sourceDate,
      Double dissolvedOxygen,
      long version) {}

  private final ReportRepository reports;
  private final Areas areas;
  private final Photos photos;

  ReportService(ReportRepository reports, Areas areas, Photos photos) {
    this.reports = reports;
    this.areas = areas;
    this.photos = photos;
  }

  @Transactional(isolation = Isolation.READ_COMMITTED)
  public CoastalReport.View submit(Submission submission, Account user) {
    Coast.check(submission.area, submission.lat, submission.lon);
    areas.lock(submission.area).orElseThrow();
    // Serialize arrivals in the same town so two simultaneous observers can corroborate each other.
    var existing = reports.findById(submission.id.toString());
    if (existing.isPresent()) {
      if (existing.get().owner() != user.getId()) throw new ResponseStatusException(HttpStatus.CONFLICT);
      return existing.get().view();
    }
    Instant now = Instant.now();
    if (submission.observedAt.isAfter(now.plusSeconds(300)))
      throw Coast.bad("Observation time is in the future.");
    var report = new CoastalReport(submission, user.getId(), now);
    var candidates =
        reports.findByAreaAndHazardAndObservedAtBetweenAndStatusNot(
            submission.area,
            submission.hazard,
            submission.observedAt.minus(REVIEW_WINDOW),
            submission.observedAt.plus(REVIEW_WINDOW),
            CoastalReport.Status.DISMISSED);
    for (var other : candidates) {
      if (report.independentAndNearby(other)) {
        other.prioritize();
        report.prioritize();
      }
    }
    reports.save(report);
    if (submission.photo != null && !submission.photo.isBlank())
      photos.save(new EvidencePhoto(submission.id.toString(), EvidencePhoto.jpeg(submission.photo)));
    return report.view();
  }

  CoastalReport get(String id) {
    return reports
        .findById(id)
        .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND));
  }

  @Transactional
  public CoastalReport.View review(String id, Decision decision, Account admin) {
    var report = get(id);
    report.review(decision, admin.getId(), Instant.now());
    reports.flush();
    return report.view();
  }

  public byte[] photo(String id, Account viewer) {
    var report = get(id);
    if (report.owner() != viewer.getId() && !viewer.isAdmin())
      throw new ResponseStatusException(HttpStatus.FORBIDDEN);
    return photos
        .findById(id)
        .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND))
        .getBytes();
  }
}
