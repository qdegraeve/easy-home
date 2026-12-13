# The photo gallery, the same for a plant, an equipment and a task (ADR 0016): a photo added in one gesture, seen in
# large among the others, dated, deleted. The subject comes from the URL only (plants/:plant_id/photos…), through
# policy_scope; each photo is looked up among the subject's own. The photos of a task are those taken from its sheet,
# even when they belong to its element (Task#photos).
class PhotosController < ApplicationController
  SUBJECTS = { plant_id: Plant, equipment_id: Equipment, task_id: Task }.freeze

  before_action :set_subject

  # Added from the sheet of a task, a photo names it; on a task of an element, it belongs to the element (Photo#task).
  def create
    task = @subject if @subject.is_a?(Task)
    subject = task&.subject || @subject
    authorize Photo.new(subject:, task:)
    result = Photos::Add.new.call(subject:, task:, file: params.expect(photo: [ :file ])[:file])

    if result.success?
      redirect_to helpers.photos_home_path(@subject), notice: t(".success")
    else
      code, upload = result.failure
      alert = code == :invalid ? upload.errors.full_messages.to_sentence : t(".#{code}")
      redirect_to helpers.photos_home_path(@subject), alert:
    end
  end

  # All the photos of the subject, the oldest first (left is the past): the viewer scrolls through them.
  def show
    @photo = find_photo
    @photos = viewer_photos.with_attached_image.to_a.reverse
    @index = @photos.index(@photo)
    @older = @photos[@index - 1] if @index.positive?
    @newer = @photos[@index + 1]
  end

  # The date of the photo, on its own page (a native modal in the Android app, like every /edit page).
  def edit
    @photo = find_photo
  end

  def update
    @photo = find_photo

    if @photo.update(params.expect(photo: [ :taken_at ]))
      redirect_to polymorphic_path([ @subject, @photo ]), notice: t(".success")
    else
      render :edit, status: :unprocessable_content
    end
  end

  # On to the next photo, as in a gallery (the newer one, else the older one), or back to the subject when none is left.
  def destroy
    photo = find_photo
    next_photo = next_photo_after(photo)
    photo.destroy!
    flash[:notice] = t(".success")

    if next_photo
      redirect_to polymorphic_path([ @subject, next_photo ]), status: :see_other
    elsif @subject.is_a?(Task)
      # Opened from the sheet of the task, a modal in the app: the photo screen is dismissed, back to it.
      recede_or_redirect_to helpers.photos_home_path(@subject), status: :see_other
    else
      redirect_to helpers.photos_home_path(@subject), status: :see_other
    end
  end

  private

  def set_subject
    key, model = SUBJECTS.find { |param, _| request.path_parameters.key?(param) }
    @subject = policy_scope(model).find(request.path_parameters[key])
  end

  def find_photo
    viewer_photos.find(params[:id]).tap { |photo| authorize photo }
  end

  # A task shows those of its sheet, and for a task of the house those of its comments too (Task#viewer_photos).
  def viewer_photos
    @subject.is_a?(Task) ? @subject.viewer_photos : @subject.photos
  end

  # The photos of a subject are newest first.
  def next_photo_after(photo)
    photos = viewer_photos.to_a
    index = photos.index(photo)
    index.positive? ? photos[index - 1] : photos[index + 1]
  end
end
