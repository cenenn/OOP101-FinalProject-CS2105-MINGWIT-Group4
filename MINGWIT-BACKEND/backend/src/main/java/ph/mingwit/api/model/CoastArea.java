package ph.mingwit.api.model;

import jakarta.persistence.Entity;
import jakarta.persistence.Id;

@Entity
public class CoastArea {
  @Id String name;

  protected CoastArea() {}

  public CoastArea(String name) {
    this.name = name;
  }
}
