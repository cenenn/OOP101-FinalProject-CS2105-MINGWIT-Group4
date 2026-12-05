package ph.mingwit.api.model;

import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Column;

import java.time.Instant;
import java.time.LocalDate;

import ph.mingwit.api.controller.Advisories;

@Entity
public class Bulletin {
  @Id
  @GeneratedValue(strategy = GenerationType.IDENTITY)
  Long id;

  String area, title;
  @Column(length = 1500)
  String body, source;
  LocalDate sourceDate;
  Instant publishedAt, withdrawnAt;
  String delivery;

  protected Bulletin() {}

  public Bulletin(Advisories.Input b) {
    area = b.area();
    title = b.title();
    body = b.body();
    source = b.source();
    sourceDate = b.sourceDate();
    publishedAt = Instant.now();
    delivery = "PENDING";
  }

  public View view() {
    return new View(id, area, title, body, source, sourceDate, publishedAt, withdrawnAt);
  }

  public record View(
      Long id,
      String area,
      String title,
      String body,
      String source,
      LocalDate sourceDate,
      Instant publishedAt,
      Instant withdrawnAt) {}

  public Long getId() {
    return id;
  }

  public String getArea() {
    return area;
  }

  public String getTitle() {
    return title;
  }

  public Instant getPublishedAt() {
    return publishedAt;
  }
  public void withdraw() {
    if (withdrawnAt == null) withdrawnAt = Instant.now();
  }
}
