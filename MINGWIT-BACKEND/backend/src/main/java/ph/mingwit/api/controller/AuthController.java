package ph.mingwit.api.controller;

import jakarta.validation.Valid;
import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;
import java.nio.charset.StandardCharsets;
import java.security.SecureRandom;
import java.util.Locale;
import java.util.Base64;

import org.springframework.http.HttpStatus;
import org.springframework.security.crypto.bcrypt.BCryptPasswordEncoder;

import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestHeader;
import org.springframework.web.server.ResponseStatusException;
import ph.mingwit.api.repository.Accounts;
import ph.mingwit.api.repository.Sessions;
import ph.mingwit.api.model.Account;
import ph.mingwit.api.model.Role;
import ph.mingwit.api.model.LoginSession;
import ph.mingwit.api.config.Access;
import ph.mingwit.api.util.Coast;

@RestController
@RequestMapping("/api/auth")
public class AuthController {
  record Credentials(
      @Email @NotBlank @Size(max = 180) String email,
      @NotBlank @Size(max = 72) String password,
      @Size(max = 100) String firstName,
      @Size(max = 100) String lastName,
      @Size(max = 150) String municipality,
      @Size(max = 150) String barangay) {
  }

  record SignedIn(String token, String email, Role role) {
  }

  record SessionProfile(String email, Role role) {
  }

  @GetMapping("/session")
  SessionProfile session(@AuthenticationPrincipal Account account) {
    // Access's bearer filter rejects missing, revoked, and expired tokens.
    return new SessionProfile(account.getEmail(), account.getRole());
  }

  final Accounts users;
  final Sessions sessions;
  final BCryptPasswordEncoder enc;
  final SecureRandom random = new SecureRandom();

  AuthController(Accounts u, Sessions s, BCryptPasswordEncoder e) {
    users = u;
    sessions = s;
    enc = e;
  }

  @PostMapping("/register")
  @ResponseStatus(HttpStatus.CREATED)
  SignedIn register(@Valid @RequestBody Credentials c) {
    if (c.password().length() < 10 || c.password().getBytes(StandardCharsets.UTF_8).length > 72)
      throw Coast.bad("Use at least 10 characters and at most 72 UTF-8 bytes.");
    String email = c.email().strip().toLowerCase(Locale.ROOT);
    if (users.findByEmail(email).isPresent())
      throw new ResponseStatusException(HttpStatus.CONFLICT, "Email already registered.");
    return issue(
        users.save(
            new Account(
                email,
                enc.encode(c.password()),
                Role.COMMUNITY,
                c.firstName(),
                c.lastName(),
                c.municipality(),
                c.barangay())));
  }

  @PostMapping("/login")
  SignedIn login(@Valid @RequestBody Credentials c) {
    return issue(
        users
            .findByEmail(c.email().strip().toLowerCase(Locale.ROOT))
            .filter(a -> enc.matches(c.password(), a.getPasswordHash()))
            .orElseThrow(
                () -> new ResponseStatusException(
                    HttpStatus.UNAUTHORIZED, "Check email and password.")));
  }

  SignedIn issue(Account a) {
    byte[] bytes = new byte[32];
    random.nextBytes(bytes);
    String token = Base64.getUrlEncoder().withoutPadding().encodeToString(bytes);
    sessions.save(new LoginSession(Access.digest(token), a));
    return new SignedIn(token, a.getEmail(), a.getRole());
  }

  @PostMapping("/logout")
  void logout(@RequestHeader("Authorization") String bearer) {
    sessions.deleteById(Access.digest(bearer.substring(7)));
  }
}
