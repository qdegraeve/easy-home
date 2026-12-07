# Comments (ADR 0026): added from the page of a plant or an equipment, or from the sheet of a task (comments of a task
# of an element belong to the element), then edited in place (a Turbo Frame) or deleted. Where it is written comes
# from the URL only, through policy_scope; each answer goes back to the page it came from (?return_to=), refreshed in
# place by morphing.
class CommentsController < ApplicationController
  TARGETS = { plant_id: Plant, equipment_id: Equipment, task_id: Task }.freeze

  def create
    @target = find_target
    authorize comment_on(@target)
    result = Comments::Add.new.call(author: Current.user, on: @target, params: comment_params)

    if result.success?
      redirect_to back_path(@target), notice: t(".success"), status: :see_other
    else
      code, @form = result.failure
      return redirect_to(back_path(@target), alert: t(".#{code}"), status: :see_other) unless code == :invalid

      @return_to = back_path(@target)
      render :new, status: :unprocessable_content
    end
  end

  def edit
    @comment = find_comment(:edit?)
    @return_to = back_path(@comment.task || @comment.subject)
  end

  def update
    @comment = find_comment(:update?)
    @return_to = back_path(@comment.task || @comment.subject)

    if @comment.update(params.expect(comment: [ :body ]))
      redirect_to @return_to, status: :see_other
    else
      render :edit, status: :unprocessable_content
    end
  end

  def destroy
    comment = find_comment(:destroy?)
    comment.destroy!
    redirect_to back_path(comment.task || comment.subject), notice: t(".success"), status: :see_other
  end

  private

  def find_target
    key, model = TARGETS.find { |param, _| request.path_parameters.key?(param) }
    policy_scope(model).find(request.path_parameters[key])
  end

  # The comment as it will be stored, to authorize: a task of an element writes on the element.
  def comment_on(target)
    subject = target.is_a?(Task) ? target.subject || target : target
    Comment.new(household: subject.household, subject:, task: (target if target.is_a?(Task)))
  end

  def find_comment(query)
    policy_scope(Comment).find(params[:id]).tap { |comment| authorize comment, query }
  end

  # The page the comment was written from, else the comments of its task, plant (Historique) or equipment.
  def back_path(record)
    helpers.safe_return_path(params[:return_to]) || helpers.comments_home_path(record)
  end

  def comment_params
    params.expect(comment: [ :body, :photo ])
  end
end
