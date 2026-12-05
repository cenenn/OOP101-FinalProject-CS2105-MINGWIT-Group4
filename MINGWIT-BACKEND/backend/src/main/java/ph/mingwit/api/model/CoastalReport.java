package ph.mingwit.api.model;

import jakarta.persistence.Entity;
import jakarta.persistence.Table;
import jakarta.persistence.Id;
import jakarta.persistence.Column;
import jakarta.persistence.Enumerated;
import jakarta.persistence.EnumType;
import jakarta.persistence.Version;
import jakarta.persistence.Index;
import java.time.Instant;
import java.time.LocalDate;
import java.time.ZoneId;
import org.springframework.http.HttpStatus;
import org.springframework.web.server.ResponseStatusException;
import ph.mingwit.api.service.ReportService;
import ph.mingwit.api.util.Coast;
import ph.mingwit.api.model.hazards.Hazard;
import ph.mingwit.api.model.hazards.CoastalHazard;

@Entity
@Table(
    name = "reports",
    indexes = @Index(name = "ix_report_window", columnList = "area,hazard,observedAt"))
public class CoastalReport {
  private static final double NEARBY_DISTANCE_KM = 5.0;

  public enum Status {
    PENDING_REVIEW,
    REVIEWED,
    OFFICIAL_SOURCE,
    DISMISSED
  }

  @Id private String id;
  @Version private long version;
  private long reporterId;

  @Enumerated(EnumType.STRING)
  private Hazard hazard;

  @Enumerated(EnumType.STRING)
  private Status status;

  private String area;
  private double lat, lon;

  @Column(length = 1200)
  private String description;

  private Instant observedAt, submittedAt, reviewedAt;
  private boolean priority;
  private boolean urgent;
  private boolean hasPhoto;
  private Long reviewerId;

  @Column(length = 750)
  private String note;

  @Column(length = 1300)
  private String source;

  private LocalDate sourceDate;
  private Double dissolvedOxygen;

  protected CoastalReport() {}

  public CoastalReport(ReportService.Submission submission, long owner, Instant now) {
    id = submission.id().toString();
    reporterId = owner;
    hazard = submission.hazard();
    area = submission.area();
    lat = submission.lat();
    lon = submission.lon();
    description = submission.description().strip();
    observedAt = submission.observedAt();
    submittedAt = now;
    status = Status.PENDING_REVIEW;
    urgent = submission.urgent();
    priority = urgent;
    hasPhoto = submission.photo() != null && !submission.photo().isBlank();
  }

  public boolean independentAndNearby(CoastalReport other) {
    return reporterId != other.reporterId
        && Coast.km(lat, lon, other.lat, other.lon) <= NEARBY_DISTANCE_KM;
  }

  public void prioritize() {
    priority = true;
  }

  public long owner() {
    return reporterId;
  }

  public void review(ReportService.Decision decision, long reviewer, Instant now) {
    if (decision.version() != version) {
      throw new ResponseStatusException(
          HttpStatus.CONFLICT, "This report changed. Refresh before reviewing.");
    }
    if (decision.status() == Status.PENDING_REVIEW) {
      throw Coast.bad("Choose a review decision.");
    }

    boolean official = decision.status() == Status.OFFICIAL_SOURCE;
    if (official
        && (!Coast.official(decision.source())
            || decision.sourceDate() == null
            || decision.sourceDate().isAfter(LocalDate.now(ZoneId.of("Asia/Manila")))))
      throw Coast.bad("Attach the applicable official bulletin URL and date.");
    if (decision.dissolvedOxygen() != null
        && (!official
            || hazard != Hazard.RED_TIDE
            || !Double.isFinite(decision.dissolvedOxygen())
            || decision.dissolvedOxygen() < 0))
      throw Coast.bad("Supply a nonnegative dissolved oxygen reading from the cited source.");

    status = decision.status();
    note = decision.note().strip();
    source = official ? decision.source() : null;
    sourceDate = official ? decision.sourceDate() : null;
    dissolvedOxygen = decision.dissolvedOxygen();
    reviewerId = reviewer;
    reviewedAt = now;
  }

  public View view() {
    CoastalHazard guidance = hazard.guidance();
    return new View(
        id,
        version,
        hazard,
        status,
        area,
        lat,
        lon,
        description,
        observedAt,
        submittedAt,
        priority,
        urgent,
        hasPhoto,
        note,
        source,
        sourceDate,
        dissolvedOxygen,
        reviewedAt,
        guidance.observationPrompt());
  }

  public record View(
      String id,
      long version,
      Hazard hazard,
      Status status,
      String area,
      double lat,
      double lon,
      String description,
      Instant observedAt,
      Instant submittedAt,
      boolean priority,
      boolean urgent,
      boolean hasPhoto,
      String note,
      String source,
      LocalDate sourceDate,
      Double dissolvedOxygen,
      Instant reviewedAt,
      String prompt) {}
}
