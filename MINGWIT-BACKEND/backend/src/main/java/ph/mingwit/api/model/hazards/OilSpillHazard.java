package ph.mingwit.api.model.hazards;

public final class OilSpillHazard extends CoastalHazard {
  @Override
  public String observationPrompt() {
    return "Describe the visible sheen and its extent.";
  }
}
