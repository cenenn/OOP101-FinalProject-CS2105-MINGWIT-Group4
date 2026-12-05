package ph.mingwit.api.repository;

import java.util.List;
import org.springframework.data.jpa.repository.JpaRepository;

import ph.mingwit.api.model.Article;

public interface Articles extends JpaRepository<Article, String> {
  List<Article> findTop60ByOrderByPublishedAtDesc();
}
