package ph.mingwit.api.repository;

import java.util.List;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;

import org.springframework.transaction.annotation.Transactional;

import ph.mingwit.api.model.Bulletin;

public interface Bulletins extends JpaRepository<Bulletin, Long> {
  List<Bulletin> findTop100ByOrderByPublishedAtDesc();

  List<Bulletin> findTop10ByDeliveryAndWithdrawnAtIsNullOrderByPublishedAtAsc(String state);

  @Modifying
  @Transactional
  @org.springframework.data.jpa.repository.Query(
      "update Bulletin b set b.delivery=?2 where b.id=?1")
  void delivery(Long id, String state);
}
