package ph.mingwit.api.repository;

import jakarta.persistence.LockModeType;
import java.util.Optional;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.repository.query.Param;
import ph.mingwit.api.model.CoastArea;

public interface Areas extends JpaRepository<CoastArea, String> {
  @Lock(LockModeType.PESSIMISTIC_WRITE)
  @org.springframework.data.jpa.repository.Query("select a from CoastArea a where a.name=:name")
  Optional<CoastArea> lock(@Param("name") String name);
}
