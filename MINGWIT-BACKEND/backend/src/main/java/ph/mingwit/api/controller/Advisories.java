
package ph.mingwit.api.controller;

import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.PastOrPresent;
import java.time.LocalDate;
import java.util.List;

import org.springframework.http.HttpStatus;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.server.ResponseStatusException;
import ph.mingwit.api.repository.Bulletins;
import ph.mingwit.api.model.Bulletin;
import ph.mingwit.api.util.Coast;

@RestController
@RequestMapping("/api")
public class Advisories {
  public record Input(
      @NotBlank String area,
      @NotBlank @Size(max = 120) String title,
      @NotBlank @Size(max = 1500) String body,
      @NotBlank @Size(max = 1300) String source,
      @NotNull @PastOrPresent LocalDate sourceDate) {}

  final Bulletins bulletins;
  final CoastalSources sources;

  Advisories(Bulletins b, CoastalSources sources) {
    bulletins = b;
    this.sources = sources;
  }

  @GetMapping("/advisories")
  List<Bulletin.View> list() {
    return java.util.stream.Stream.concat(
            sources.officialNotices(),
            bulletins.findTop100ByOrderByPublishedAtDesc()
                .stream()
                .map(Bulletin::view))
        .sorted(java.util.Comparator.comparing(Bulletin.View::publishedAt).reversed())
        .limit(100)
        .toList();
  }

  @GetMapping("/monitoring")
  List<Bulletin.View> monitoring() {
    return sources.monitoringUpdates()
        .sorted(java.util.Comparator.comparing(Bulletin.View::publishedAt).reversed())
        .toList();
  }

  @PostMapping("/admin/advisories")
  @ResponseStatus(HttpStatus.CREATED)
  Bulletin.View publish(@Valid @RequestBody Input b) {
    if (!Coast.official(b.source) || !Coast.towns.containsKey(b.area))
      throw Coast.bad("Choose a Batangas town and cite the official bulletin.");
    return bulletins.save(new Bulletin(b)).view();
  }

  @Transactional
  @PostMapping("/admin/advisories/{id}/withdraw")
  Bulletin.View withdraw(@PathVariable Long id) {
    var b =
        bulletins.findById(id).orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND));
    b.withdraw();
    return b.view();
  }
}
