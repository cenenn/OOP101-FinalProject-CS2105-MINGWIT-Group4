
package ph.mingwit.api.model;

import jakarta.persistence.Entity;
import jakarta.persistence.Table;
import jakarta.persistence.Id;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Column;
import jakarta.persistence.Enumerated;
import jakarta.persistence.EnumType;

@Entity
@Table(name = "accounts")
public class Account {
  @Id
  @GeneratedValue(strategy = GenerationType.IDENTITY)
  Long id;

  @Column(unique = true, nullable = false, length = 180)
  String email;

  @Column(nullable = false)
  String passwordHash;

  @Column(length = 100)
  String firstName;

  @Column(length = 100)
  String lastName;

  @Column(length = 150)
  String municipality;

  @Column(length = 150)
  String barangay;

  @Enumerated(EnumType.STRING)
  Role role;

  protected Account() {
  }

  public Account(String mail, String hash, Role role) {
    this.email = mail;
    this.passwordHash = hash;
    this.role = role;
  }

  public Account(
      String mail,
      String hash,
      Role role,
      String firstName,
      String lastName,
      String municipality,
      String barangay) {
    this(mail, hash, role);
    this.firstName = firstName;
    this.lastName = lastName;
    this.municipality = municipality;
    this.barangay = barangay;
  }

  public long getId() {
    return id;
  }

  public boolean isAdmin() {
    return role == Role.ADMIN;
  }

  public String getEmail() {
    return email;
  }

  @com.fasterxml.jackson.annotation.JsonIgnore
  public String getPasswordHash() {
    return passwordHash;
  }

  public String getFirstName() {
    return firstName;
  }

  public String getLastName() {
    return lastName;
  }

  public String getMunicipality() {
    return municipality;
  }

  public String getBarangay() {
    return barangay;
  }

  public Role getRole() {
    return role;
  }
}