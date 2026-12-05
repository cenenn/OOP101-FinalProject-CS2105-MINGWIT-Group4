package ph.mingwit.api.controller;

import java.util.List;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.server.ResponseStatusException;
import ph.mingwit.api.model.LearningMaterial;
import ph.mingwit.api.repository.LearningMaterials;

@RestController
public class LearningMaterialsController {
  final LearningMaterials repo;

  LearningMaterialsController(LearningMaterials repo) {
    this.repo = repo;
  }

  record MaterialInput(
      String title,
      String description,
      String content,
      boolean published) {}

  record MaterialView(
      String id,
      String title,
      String description,
      String content,
      boolean published,
      java.time.Instant createdAt,
      java.time.Instant updatedAt) {}

  static MaterialView view(LearningMaterial m) {
    return new MaterialView(
        m.getId(), m.getTitle(), m.getDescription(), m.getContent(),
        m.isPublished(), m.getCreatedAt(), m.getUpdatedAt());
  }

  static void validate(MaterialInput input) {
    if (input == null || input.title() == null || input.content() == null)
      throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Title and content are required.");

    if (input.title().isBlank() || input.title().length() > 200)
      throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Title must be 1-200 characters.");

    if (input.content().isBlank())
      throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Content is required.");

    if (input.description() != null && input.description().length() > 2000)
      throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Description is too long.");
  }

  @GetMapping("/api/learning-materials")
  List<MaterialView> published() {
    return repo.findByPublishedTrueOrderByUpdatedAtDesc()
        .stream().map(LearningMaterialsController::view).toList();
  }

  @GetMapping("/api/admin/learning-materials")
  List<MaterialView> all() {
    return repo.findAllByOrderByUpdatedAtDesc()
        .stream().map(LearningMaterialsController::view).toList();
  }

  @PostMapping("/api/admin/learning-materials")
  @ResponseStatus(HttpStatus.CREATED)
  MaterialView create(@RequestBody MaterialInput input) {
    validate(input);
    var material = new LearningMaterial(
        input.title().trim(),
        input.description() == null ? "" : input.description().trim(),
        input.content().trim(),
        input.published());
    return view(repo.save(material));
  }

  @PutMapping("/api/admin/learning-materials/{id}")
  MaterialView update(@PathVariable String id, @RequestBody MaterialInput input) {
    validate(input);
    var material = repo.findById(id)
        .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Material not found."));

    material.update(
        input.title().trim(),
        input.description() == null ? "" : input.description().trim(),
        input.content().trim(),
        input.published());

    return view(repo.save(material));
  }

  @DeleteMapping("/api/admin/learning-materials/{id}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  void delete(@PathVariable String id) {
    var material = repo.findById(id)
        .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Material not found."));
    repo.delete(material);
  }
}
