module Comments
  # Adds a comment (ADR 0026) where it is written (on:): the page of a plant or an equipment, or the sheet of a task.
  # Written from a task of an element, it belongs to the element and names the task; a task of the house is its own
  # subject. An optional photo becomes one of the subject's photos, in the same transaction.
  class Add
    include Dry::Monads[:result, :do]

    def call(author:, on:, params:)
      task = on if on.is_a?(Task)
      subject = yield check_subject(task&.subject || on)
      form = yield validate(params)
      comment = yield create_comment(author:, subject:, task:, form:)

      Success(comment)
    end

    private

    def check_subject(subject)
      subject.archived? ? Failure[:subject_archived, subject] : Success(subject)
    end

    def validate(params)
      form = CommentForm.new(params.to_h)
      form.valid? ? Success(form) : Failure[:invalid, form]
    end

    def create_comment(author:, subject:, task:, form:)
      ActiveRecord::Base.transaction do
        photo = yield add_photo(subject, form) if form.photo.present?
        Success(Comment.create!(household: subject.household, author:, subject:, task:, photo:, body: form.body))
      end
    end

    def add_photo(subject, form)
      Photos::Add.new.call(subject:, file: form.photo).or do |(_code, upload)|
        upload.errors.messages_for(:file).each { |message| form.errors.add(:photo, message) }
        Failure[:invalid, form]
      end
    end
  end
end
