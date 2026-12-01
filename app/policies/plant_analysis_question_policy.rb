# Follow-up questions on an analysis: whoever may accept its proposals (manager and member, finished analysis, plant
# not archived) and is allowed the AI (User#ai_enabled, ADR 0008) may ask, and ask a failed question
# again.
class PlantAnalysisQuestionPolicy < ApplicationPolicy
  def create?
    PlantAnalysisPolicy.new(user, record.analysis).accept? && user.ai_enabled?
  end

  def ask_again?
    create? && record.failed?
  end
end
