package ph.mingwit.api.repository;

import java.time.Instant;
import java.util.List;
import org.springframework.data.jpa.repository.JpaRepository;
import ph.mingwit.api.model.CoastalReport;
import ph.mingwit.api.model.hazards.Hazard;

public interface ReportRepository extends JpaRepository<CoastalReport, String> {
  List<CoastalReport> findByReporterIdOrderBySubmittedAtDesc(long owner);

  List<CoastalReport> findByStatusInOrderBySubmittedAtDesc(List<CoastalReport.Status> visible);

  List<CoastalReport> findAllByOrderByPriorityDescSubmittedAtDesc();

  List<CoastalReport> findByAreaAndHazardAndObservedAtBetweenAndStatusNot(
      String town, Hazard hazard, Instant earliest, Instant latest, CoastalReport.Status ignored);
}
