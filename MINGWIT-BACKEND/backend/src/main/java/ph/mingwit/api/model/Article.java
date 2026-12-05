package ph.mingwit.api.model;

import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Column;
import java.time.Instant;

import ph.mingwit.api.config.Access;

@Entity
public class Article {
  @Id String id;

  @Column(length = 1024)
  String title;

  @Column(length = 2000)
  String url;

  String publisher;
  Boolean batangasMatched;
  Instant publishedAt;
  @Column(length = 2048)
  String imageUrl;

  protected Article() {}

  public Article(String title, String url, String publisher, Instant publishedAt, String imageUrl) {
    id = Access.digest(url);
    this.title = title;
    this.url = url;
    this.publisher = publisher;
    this.publishedAt = publishedAt;
    this.imageUrl = imageUrl;
    this.batangasMatched = true; // NewsFeed checked the publisher's title and summary.
  }

  public boolean isBatangasMatched() { return Boolean.TRUE.equals(batangasMatched); }

  public String getImageUrl() {
    return imageUrl;
  }

  public String getTitle() {
    return title;
  }

  public String getUrl() {
    return url;
  }

  public String getPublisher() {
    return publisher;
  }

  public Instant getPublishedAt() {
    return publishedAt;
  }
}
