module Admin
  # The equipment catalogue (EquipmentItem): the free weights, machines and machine types users
  # pick for a lift. Every user adds to it, renames or deletes (owner, 2026-12-01). A rename is carried
  # to exercises and plans, not logged workouts (EquipmentItem#rename_on_lifts); a deleted item's name stays.
  class EquipmentItemsController < ApplicationController
    before_action :set_item, only: [:edit, :update, :destroy]

    def index
      @items = EquipmentItem.order(:name).group_by(&:kind)
      # "Add a machine" in a lift's equipment form opens it on Machines (?kind=machine).
      @item = EquipmentItem.new(kind: params[:kind].presence_in(EquipmentItem::KINDS.keys) || "free_weights")
    end

    def create
      @item = EquipmentItem.new(item_params)
      if @item.save
        kind = t("flash.admin.equipment_items.create.kinds.#{@item.kind}")
        redirect_to admin_equipment_items_path,
                    notice: t("flash.admin.equipment_items.create.added", name: helpers.name_text(@item.name), kind:)
      else
        @items = EquipmentItem.order(:name).group_by(&:kind)
        render :index, status: :unprocessable_content
      end
    end

    def edit
    end

    def update
      if @item.update(item_params)
        redirect_to admin_equipment_items_path,
                    notice: t("flash.admin.equipment_items.update.saved", name: helpers.name_text(@item.name))
      else
        render :edit, status: :unprocessable_content
      end
    end

    def destroy
      @item.destroy!
      redirect_to admin_equipment_items_path,
                  notice: t("flash.admin.equipment_items.destroy.deleted", name: helpers.name_text(@item.name)),
                  status: :see_other
    end

    private

    def set_item
      @item = EquipmentItem.find(params[:id])
    end

    def item_params
      params.expect(equipment_item: [:name, :name_pt, :kind])
    end
  end
end
