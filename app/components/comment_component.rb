# One comment of a thread (ADR 0026): who (their avatar and name, or "Un ancien membre"), when (relative for a week,
# then the date), the task it was written from when shown on the element ("via Tailler"), the text, the photo, and
# "Modifier" (in place, a Turbo Frame) and "Supprimer" for whoever may. Links leave the frame for the whole page.
#
#   render CommentComponent.new(comment:, return_to: request.fullpath, via_task: true, editable: true)
class CommentComponent < ApplicationComponent
  RELATIVE_FOR = 7.days

  # stay: its deletion is answered in the dialog it is shown in (the notes of a recipe), not by leaving for the page.
  def initialize(comment:, return_to:, via_task: false, editable: false, deletable: false, stay: false)
    @comment = comment
    @return_to = return_to
    @via_task = via_task
    @editable = editable
    @deletable = deletable
    @stay = stay
  end

  private

  attr_reader :comment, :return_to, :editable, :deletable

  def delete_form_data(confirm)
    @stay ? confirm.merge(turbo_frame: "modal") : confirm
  end

  def via_task
    comment.task if @via_task && comment.via_task?
  end

  def author_name
    comment.author&.display_name || t(".former_member")
  end

  # "à l'instant", "il y a 2 heures", then "jeu 3 déc." past a week.
  def written_at
    elapsed = Time.current - comment.created_at
    return t(".just_now") if elapsed < 1.minute
    return t(".ago", time: helpers.time_ago_in_words(comment.created_at)) if elapsed < RELATIVE_FOR

    l(comment.created_at.to_date, format: :day)
  end

  def edited?
    comment.updated_at > comment.created_at
  end

  def photo_path
    helpers.polymorphic_path([ comment.subject, comment.photo ])
  end
end
