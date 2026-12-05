package ph.mingwit.api.repository;

import java.util.Optional;

import org.springframework.data.jpa.repository.JpaRepository;

import ph.mingwit.api.model.Account;

public interface Accounts extends JpaRepository<Account, Long> {
  Optional<Account> findByEmail(String email);
}
