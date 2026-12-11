# Where the photos of a subject live: the Photos tab of a plant or an equipment, the sheet of a task.
module PhotosHelper
  def photos_home_path(subject)
    subject.is_a?(Task) ? task_path(subject) : polymorphic_path(subject, tab: "photos")
  end

  # The name shown for the subject of a photo: a task by its title.
  def photo_subject_name(subject)
    subject.is_a?(Task) ? subject.title : subject.name
  end

  # The photo chosen as the face of a plant: the other subjects have none.
  def cover_photo?(subject, photo)
    subject.is_a?(Plant) && photo.id == subject.cover_photo_id
  end
end
