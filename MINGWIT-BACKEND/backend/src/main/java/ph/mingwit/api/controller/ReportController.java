package ph.mingwit.api.controller;

import jakarta.validation.Valid;
import java.util.List;
import org.springframework.boot.ApplicationRunner;
import org.springframework.context.annotation.Bean;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.http.CacheControl;
import org.springframework.http.MediaType;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PatchMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.PathVariable;
import ph.mingwit.api.service.ReportService;
import ph.mingwit.api.repository.Areas;
import ph.mingwit.api.repository.ReportRepository;
import ph.mingwit.api.model.Account;
import ph.mingwit.api.model.CoastalReport;
import ph.mingwit.api.model.CoastArea;
import ph.mingwit.api.util.Coast;

@RestController
@RequestMapping("/api")
public class ReportController {
  private final ReportService service;
  private final ReportRepository reports;

  ReportController(ReportService service, ReportRepository reports) {
    this.service = service;
    this.reports = reports;
  }

  @Bean
  ApplicationRunner seedTowns(Areas areas) {
    return args -> {
      for (String town : Coast.townNames()) {
        if (!areas.existsById(town)) {
          areas.save(new CoastArea(town));
        }
      }
    };
  }

  @PostMapping("/reports")
  @ResponseStatus(HttpStatus.CREATED)
  CoastalReport.View submit(
      @Valid @RequestBody ReportService.Submission submission, @AuthenticationPrincipal Account user) {
    return service.submit(submission, user);
  }

  @GetMapping("/reports/mine")
  List<CoastalReport.View> own(@AuthenticationPrincipal Account user) {
    return reports.findByReporterIdOrderBySubmittedAtDesc(user.getId()).stream()
        .map(report -> report.view())
        .toList();
  }

  @GetMapping("/map")
  List<CoastalReport.View> map() {
    return reports
        .findByStatusInOrderBySubmittedAtDesc(
            List.of(CoastalReport.Status.REVIEWED, CoastalReport.Status.OFFICIAL_SOURCE))
        .stream()
        .map(report -> report.view())
        .toList();
  }

  @GetMapping("/admin/reports")
  List<CoastalReport.View> queue() {
    return reports.findAllByOrderByPriorityDescSubmittedAtDesc().stream()
        .map(report -> report.view())
        .toList();
  }

  @PatchMapping("/admin/reports/{id}")
  CoastalReport.View decide(
      @PathVariable String id,
      @Valid @RequestBody ReportService.Decision decision,
      @AuthenticationPrincipal Account user) {
    return service.review(id, decision, user);
  }

  @GetMapping("/reports/{id}/photo")
  ResponseEntity<byte[]> photo(@PathVariable String id, @AuthenticationPrincipal Account user) {
    return ResponseEntity.ok()
        .cacheControl(CacheControl.noStore())
        .contentType(MediaType.IMAGE_JPEG)
        .body(service.photo(id, user));
  }
}
