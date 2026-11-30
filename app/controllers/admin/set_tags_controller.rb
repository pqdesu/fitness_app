module Admin
  # The tags users mark sets with (SetTag). Every user adds, renames or deletes them (owner,
  # 2026-12-01); deleting one takes it off every set.
  class SetTagsController < ApplicationController
    before_action :set_tag, only: [:edit, :update, :destroy]

    def index
      @tags = SetTag.order(:name)
      @tag = SetTag.new
    end

    def create
      @tag = SetTag.new(tag_params)
      if @tag.save
        redirect_to admin_set_tags_path, notice: t("flash.admin.set_tags.create.added", name: helpers.name_text(@tag.name))
      else
        @tags = SetTag.order(:name)
        render :index, status: :unprocessable_content
      end
    end

    def edit
    end

    def update
      if @tag.update(tag_params)
        redirect_to admin_set_tags_path, notice: t("flash.admin.set_tags.update.saved", name: helpers.name_text(@tag.name))
      else
        render :edit, status: :unprocessable_content
      end
    end

    def destroy
      @tag.destroy!
      redirect_to admin_set_tags_path, notice: t("flash.admin.set_tags.destroy.deleted", name: helpers.name_text(@tag.name)),
                                       status: :see_other
    end

    private

    def set_tag
      @tag = SetTag.find(params[:id])
    end

    def tag_params
      params.expect(set_tag: [:name, :name_pt])
    end
  end
end
