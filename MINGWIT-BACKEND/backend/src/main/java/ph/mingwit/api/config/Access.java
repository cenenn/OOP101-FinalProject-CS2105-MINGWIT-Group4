package ph.mingwit.api.config;

import jakarta.servlet.FilterChain;
import jakarta.servlet.ServletException;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;

import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import java.time.Instant;
import java.util.List;
import java.util.Set;
import java.util.Locale;
import java.util.HexFormat;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.ApplicationRunner;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;

import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.security.config.annotation.web.builders.HttpSecurity;
import org.springframework.security.config.http.SessionCreationPolicy;
import org.springframework.security.core.authority.SimpleGrantedAuthority;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.security.crypto.bcrypt.BCryptPasswordEncoder;
import org.springframework.security.web.SecurityFilterChain;
import org.springframework.security.web.authentication.UsernamePasswordAuthenticationFilter;

import org.springframework.web.filter.OncePerRequestFilter;
import ph.mingwit.api.model.Account;
import ph.mingwit.api.model.Role;
import ph.mingwit.api.repository.Accounts;
import ph.mingwit.api.repository.Sessions;

@Configuration
public class Access {
  @Bean
  BCryptPasswordEncoder passwordEncoder() {
    return new BCryptPasswordEncoder();
  }

  @Bean
  SecurityFilterChain apiSecurity(HttpSecurity http, Sessions sessions) throws Exception {
    var filter =
        new OncePerRequestFilter() {
          protected void doFilterInternal(
              HttpServletRequest req, HttpServletResponse res, FilterChain chain)
              throws IOException, ServletException {
            String value = req.getHeader("Authorization");
            if (value != null && value.startsWith("Bearer "))
              sessions
                  .findById(digest(value.substring(7)))
                  .filter(s -> s.getExpires().isAfter(Instant.now()))
                  .ifPresent(
                      s ->
                          SecurityContextHolder.getContext()
                              .setAuthentication(
                                  new UsernamePasswordAuthenticationToken(
                                      s.getAccount(),
                                      null,
                                      List.of(
                                          new SimpleGrantedAuthority("ROLE_" + s.getAccount().getRole())))));
            chain.doFilter(req, res);
          }
        };
    return http.csrf(c -> c.disable())
        .sessionManagement(s -> s.sessionCreationPolicy(SessionCreationPolicy.STATELESS))
        .exceptionHandling(e -> e.authenticationEntryPoint((q, r, x) -> r.sendError(401)))
        .authorizeHttpRequests(
            a ->
                a.requestMatchers("/api/auth/register", "/api/auth/login", "/error")
                    .permitAll()
                    .requestMatchers("/api/admin/**")
                    .hasRole("ADMIN")
                    .anyRequest()
                    .authenticated())
        .addFilterBefore(filter, UsernamePasswordAuthenticationFilter.class)
        .build();
  }

  public static String digest(String s) {
    try {
      return HexFormat.of()
          .formatHex(
              MessageDigest.getInstance("SHA-256").digest(s.getBytes(StandardCharsets.UTF_8)));
    } catch (NoSuchAlgorithmException e) {
      throw new IllegalStateException(e);
    }
  }

  @Bean
  ApplicationRunner adminAccount(
      Accounts users,
      BCryptPasswordEncoder enc,
      @Value("${MINGWIT_ADMIN_EMAIL:}") String mail,
      @Value("${MINGWIT_ADMIN_PASSWORD:}") String password) {
    return args -> {
      if (mail.isBlank() && password.isBlank()) return;
      if (mail.isBlank()
          || password.length() < 12
          || password.getBytes(StandardCharsets.UTF_8).length > 72)
        throw new IllegalStateException("Set both admin variables with a 12–72 byte password.");
      String email = mail.strip().toLowerCase(Locale.ROOT);
      var existing = users.findByEmail(email);
      if (existing.isEmpty()) users.save(new Account(email, enc.encode(password), Role.ADMIN));
      else if (existing.get().getRole() != Role.ADMIN)
        throw new IllegalStateException("That email already belongs to a community user.");
    };
  }
}
