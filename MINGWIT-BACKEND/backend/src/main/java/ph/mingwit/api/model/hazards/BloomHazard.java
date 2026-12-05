package ph.mingwit.api.model.hazards;

public final class BloomHazard extends CoastalHazard {
  @Override
  public String observationPrompt() {
    return "Describe the water color and patch extent.";
  }
}
