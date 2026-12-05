package ph.mingwit.api.model.hazards;

public final class OtherHazard extends CoastalHazard {
  @Override
  public String observationPrompt() {
    return "Describe what you observed, where and when.";
  }
}
