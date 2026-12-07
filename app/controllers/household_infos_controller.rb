# "Infos pratiques" (UX review v3), a section of Maison: the Wi-Fi, the gate code, where the meters are, a useful
# contact, by group of the catalogue. Members add and change them; a sensitive value is masked until "Afficher".
# "new" without a kind first asks which one (?kind=wifi prefills the form with its name).
class HouseholdInfosController < ApplicationController
  def index
    @household = current_household
    return redirect_to(new_household_path) unless @household

    authorize @household, :show?
    @inventory = house_inventory(@household)
    infos = policy_scope(HouseholdInfo).where(household: @household).order(:created_at).to_a
    groups = Catalogue.info_kinds.map(&:group).uniq
    @groups = infos.group_by { |info| info.kind_info.group }.sort_by { |group, _| groups.index(group) }
    no_store # codes and passwords: never in a cache
  end

  def new
    household = current_household
    return redirect_to(new_household_path) unless household

    kind = Catalogue.info_kind(params[:kind])
    @info = household.infos.build(kind: kind&.key, title: kind&.name)
    authorize @info
  end

  def create
    household = current_household
    return redirect_to(new_household_path) unless household

    @info = household.infos.build(info_params(:kind))
    authorize @info

    if @info.save
      redirect_to household_infos_path, notice: t(".success", title: @info.title)
    else
      render :new, status: :unprocessable_content
    end
  end

  def edit
    @info = find_info
    no_store
  end

  def update
    @info = find_info

    if @info.update(info_params)
      redirect_to household_infos_path, notice: t(".success", title: @info.title)
    else
      render :edit, status: :unprocessable_content
    end
  end

  def destroy
    info = find_info
    info.destroy!
    redirect_to household_infos_path, notice: t(".success", title: info.title), status: :see_other
  end

  private

  def find_info
    policy_scope(HouseholdInfo).find(params[:id]).tap { |info| authorize info }
  end

  # The kind is chosen once, when adding (it gives the labels of the form).
  def info_params(*extra)
    params.expect(household_info: [ *extra, :title, :value, :detail, :sensitive ])
  end
end
