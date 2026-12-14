# The useful addresses of the household (ADR 0029, "Adresses"): a doctor, a plumber, a restaurant, grouped by category
# with the favorites first. show is the sheet of an address: a modal over the list (a page when visited directly).
# Members add and change them; a guest never sees them.
class ContactsController < ApplicationController
  def index
    @household = current_household
    return redirect_to(new_household_path) unless @household

    authorize @household, :manage?
    @groups = ContactGroupsQuery.new(policy_scope(Contact).where(household: @household)).call
  end

  def show
    @contact = find_contact
  end

  def new
    household = current_household
    return redirect_to(new_household_path) unless household

    @contact = household.contacts.build(category: "other")
    authorize @contact
  end

  def create
    household = current_household
    return redirect_to(new_household_path) unless household

    @contact = household.contacts.build(contact_params)
    authorize @contact

    if @contact.save
      redirect_to contacts_path, notice: t(".success", name: @contact.name)
    else
      render :new, status: :unprocessable_content
    end
  end

  def edit
    @contact = find_contact
  end

  def update
    @contact = find_contact

    if @contact.update(contact_params)
      redirect_to contacts_path, notice: t(".success", name: @contact.name)
    else
      render :edit, status: :unprocessable_content
    end
  end

  def destroy
    contact = find_contact
    contact.destroy!
    redirect_to contacts_path, notice: t(".success", name: contact.name), status: :see_other
  end

  private

  def find_contact
    policy_scope(Contact).find(params[:id]).tap { |contact| authorize contact }
  end

  def contact_params
    params.expect(contact: [ :name, :category, :phone, :address, :url, :notes, :favorite ])
  end
end
