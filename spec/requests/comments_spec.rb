require "rails_helper"

# Comments (ADR 0026): added from a plant, an equipment or a task, edited and deleted; who may, through the policy.
RSpec.describe "Comments", type: :request do
  let(:household) { create(:household) }
  let(:me) { create(:household_member, household:, role: :member).user }
  let(:plant) { create(:plant, :watered, household:, name: "Citronnier") }
  let(:picture) { Rack::Test::UploadedFile.new(file_fixture("plant.png"), "image/png") }

  def sign_in(user)
    post session_path, params: { email: user.email, password: "passwordpassword" }
  end

  before { sign_in(me) }

  describe "adding" do
    it "adds a comment on a plant and goes back to the page it came from, with the thread" do
      page = plant_path(plant, tab: "comments")

      post plant_comments_path(plant), params: { comment: { body: "Feuilles jaunes." }, return_to: page }

      expect(response).to redirect_to(page)
      expect(plant.comments.sole).to have_attributes(body: "Feuilles jaunes.", author: me)
      follow_redirect!
      expect(response.body).to include("Commentaire ajouté.", "Feuilles jaunes.")
    end

    it "puts a comment written from a task of an equipment on the equipment, shown on both" do
      equipment = create(:equipment, household:, name: "Piscine")
      task = create(:task, household:, subject: equipment, template_key: nil, title: "Nettoyer le filtre")

      post task_comments_path(task), params: { comment: { body: "Filtre très sale.", photo: picture } }

      expect(response).to redirect_to(task_path(task))
      comment = equipment.comments.sole
      expect(comment).to have_attributes(task:, photo: equipment.photos.sole)
      get equipment_path(equipment, tab: "comments")
      expect(response.body).to include("Filtre très sale.", "via Nettoyer le filtre")
      get task_path(task)
      expect(response.body).to include("Filtre très sale.")
    end

    it "shows a refused photo with the text typed, nothing stored" do
      post plant_comments_path(plant),
           params: { comment: { body: "Et là ?", photo: Rack::Test::UploadedFile.new(file_fixture("not_an_image.jpg")) } }

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include("Et là ?", "n&#39;est pas une image")
      expect(Comment.count).to eq(0)
    end

    it "never goes back to another site" do
      post plant_comments_path(plant), params: { comment: { body: "Ok" }, return_to: "//evil.example" }

      expect(response).to redirect_to(plant_path(plant, tab: "comments"))
    end

    it "refuses a plant of another household, and an archived one" do
      elsewhere = create(:plant)
      post plant_comments_path(elsewhere), params: { comment: { body: "Coucou" } }
      expect(response).to have_http_status(:not_found)

      plant.update!(archived_at: Time.current)
      post plant_comments_path(plant), params: { comment: { body: "Coucou" } }
      expect(response).to have_http_status(:forbidden)
      expect(Comment.count).to eq(0)
    end
  end

  describe "editing and deleting" do
    let!(:mine) { create(:comment, plant:, author: me, body: "Premier jet") }
    let!(:theirs) { create(:comment, plant:, author: create(:household_member, household:).user, body: "Autre") }

    it "edits the text of my comment, in its frame, and refuses another's" do
      get edit_comment_path(mine, return_to: plant_path(plant))
      expect(response.body).to include("Premier jet", %(id="comment_#{mine.id}"))

      patch comment_path(mine), params: { comment: { body: "Corrigé" }, return_to: plant_path(plant) }
      expect(response).to redirect_to(plant_path(plant))
      expect(mine.reload.body).to eq("Corrigé")

      patch comment_path(mine), params: { comment: { body: " " } }
      expect(response).to have_http_status(:unprocessable_content)

      patch comment_path(theirs), params: { comment: { body: "Piraté" } }
      expect(response).to have_http_status(:forbidden)
      expect(theirs.reload.body).to eq("Autre")
    end

    it "deletes my comment but not another's, unless I manage the household" do
      delete comment_path(mine)
      expect(response).to redirect_to(plant_path(plant, tab: "comments"))
      expect(Comment.exists?(mine.id)).to be(false)

      delete comment_path(theirs)
      expect(response).to have_http_status(:forbidden)

      me.household_members.sole.update!(role: :manager)
      delete comment_path(theirs)
      expect(Comment.exists?(theirs.id)).to be(false)
    end

    it "finds no comment of another household" do
      elsewhere = create(:comment)

      get edit_comment_path(elsewhere)
      expect(response).to have_http_status(:not_found)
      delete comment_path(elsewhere)
      expect(response).to have_http_status(:not_found)
    end
  end

  describe "guests" do
    let(:guest) { create(:household_member, household:, role: :guest) }

    before do
      Members::SetGuestAccess.new.call(member: guest, params: { subjects: [ "Plant:#{plant.id}" ] })
      create(:comment, plant:, body: "Arrosé hier soir")
      sign_in(guest.user)
    end

    it "lets an active guest read and write on what is opened to them, from a task too" do
      get plant_path(plant, tab: "comments")
      expect(response.body).to include("Arrosé hier soir", "Publier")

      post task_comments_path(plant.watering_task), params: { comment: { body: "Terre encore humide." } }
      expect(plant.comments.find_by(author: guest.user)).to have_attributes(task: plant.watering_task)
    end

    it "lets a read-only guest read only" do
      guest.update!(guest_read_only: true)

      get plant_path(plant, tab: "comments")
      expect(response.body).to include("Arrosé hier soir")
      expect(response.body).not_to include("Publier")

      post plant_comments_path(plant), params: { comment: { body: "Coucou" } }
      expect(response).to have_http_status(:forbidden)
    end
  end
end
