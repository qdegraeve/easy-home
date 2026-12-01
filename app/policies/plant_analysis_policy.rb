# AI analyses of a plant: managers and members, who manage the plant; not a guest, even with the plant opened.
# An archived plant gets no new analysis, and its
# analyses' proposals cannot be accepted; only a finished analysis has proposals.
class PlantAnalysisPolicy < ApplicationPolicy
  def show?
    PlantPolicy.new(user, record.plant).update?
  end

  # Launching an analysis uses the AI: only for an account allowed to (User#ai_enabled, ADR 0008).
  def create?
    show? && !record.plant.archived? && user.ai_enabled?
  end

  def new?
    create?
  end

  # Accepting a proposal calls no AI: whoever manages the plant, AI allowed or not.
  def accept?
    show? && !record.plant.archived? && record.done?
  end
end
