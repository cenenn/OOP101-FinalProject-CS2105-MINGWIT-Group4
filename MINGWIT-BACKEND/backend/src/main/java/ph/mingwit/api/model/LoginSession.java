package ph.mingwit.api.model;

import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.ManyToOne;

import java.time.Instant;

@Entity
public class LoginSession {
  @Id String digest;

  @ManyToOne(optional = false)
  Account account;

  Instant expires;

  protected LoginSession() {}

  public LoginSession(String digest, Account a) {
    this.digest = digest;
    account = a;
    expires = Instant.now().plusSeconds(7 * 86400);
  }

  public Instant getExpires() {
    return expires;
  }

  public Account getAccount() {
    return account;
  }
}
