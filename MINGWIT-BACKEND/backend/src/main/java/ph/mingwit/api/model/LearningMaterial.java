package ph.mingwit.api.model;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import java.time.Instant;
import java.util.UUID;

@Entity
public class LearningMaterial {
  @Id
  String id;

  @Column(nullable = false, length = 200)
  String title;

  @Column(length = 2000)
  String description;

  @Column(nullable = false, columnDefinition = "TEXT")
  String content;

  @Column(nullable = false)
  boolean published = false;

  Instant createdAt;
  Instant updatedAt;

  protected LearningMaterial() {}

  public LearningMaterial(String title, String description, String content, boolean published) {
    this.id = UUID.randomUUID().toString();
    this.title = title;
    this.description = description;
    this.content = content;
    this.published = published;
    this.createdAt = Instant.now();
    this.updatedAt = this.createdAt;
  }

  public void update(String title, String description, String content, boolean published) {
    this.title = title;
    this.description = description;
    this.content = content;
    this.published = published;
    this.updatedAt = Instant.now();
  }

  public String getId() { return id; }
  public String getTitle() { return title; }
  public String getDescription() { return description; }
  public String getContent() { return content; }
  public boolean isPublished() { return published; }
  public Instant getCreatedAt() { return createdAt; }
  public Instant getUpdatedAt() { return updatedAt; }
}
