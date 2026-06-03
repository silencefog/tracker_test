class TagsController < ApplicationController
  before_action :set_tag, only: %i[show update destroy]

  # GET /tags
  def index
    tags = Tag.all
    render json: TagSerializer.new(tags).serializable_hash
  end

  # GET /tags/:id
  def show
    render json: TagSerializer.new(@tag).serializable_hash
  end

  # POST /tags
  def create
    tag = Tag.new(tag_params)

    if tag.save
      render json: TagSerializer.new(tag).serializable_hash, status: :created
    else
      render json: { errors: tag.errors.full_messages }, status: :unprocessable_entity
    end
  end

  # PATCH/PUT /tags/:id
  def update
    if @tag.update(tag_params)
      render json: TagSerializer.new(@tag).serializable_hash
    else
      render json: { errors: @tag.errors.full_messages }, status: :unprocessable_entity
    end
  end

  # DELETE /tags/:id
  def destroy
    @tag.destroy!
    head :no_content
  rescue ActiveRecord::RecordNotDestroyed => e
    render json: { errors: [ e.message ] }, status: :unprocessable_entity
  end

  private

  def set_tag
    @tag = Tag.find(params[:id])
  end

  def tag_params
    params.require(:tag).permit(:name, :immutable)
  end
end
