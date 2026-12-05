package ph.mingwit.api.repository;

import org.springframework.data.jpa.repository.JpaRepository;
import ph.mingwit.api.model.LoginSession;

public interface Sessions extends JpaRepository<LoginSession, String> {}
