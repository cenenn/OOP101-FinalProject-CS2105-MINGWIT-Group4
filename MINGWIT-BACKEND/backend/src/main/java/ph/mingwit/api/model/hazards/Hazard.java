package ph.mingwit.api.model.hazards;

public enum Hazard {
  RED_TIDE,
  WATER_POLLUTION,
  ILLEGAL_FISHING,
  COASTAL_EROSION,
  OIL_SPILL,
  OTHER;

  public CoastalHazard guidance() {
    return switch (this) {
      case RED_TIDE -> new BloomHazard();
      case OIL_SPILL -> new OilSpillHazard();
      default -> new OtherHazard();
    };
  }
}
