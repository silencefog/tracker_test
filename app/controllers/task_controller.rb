class TasksController < ApplicationController
  before_action :set_task, only: %i[show update destroy]

  # GET /tasks/:id
  def show
    render json: TaskSerializer.new(@task).serializable_hash
  end

  # GET /tasks?date_from=2026-11-01&date_to=2026-11-30
  def index
    date_from = params[:date_from] ? Time.zone.parse(params[:date_from]) : Time.current.beginning_of_month
    date_to = params[:date_to] ? Time.zone.parse(params[:date_to]) : Time.current.end_of_month

    # Генерируем детей для всех активных периодических задач
    Task.periodic.each do |task|
      PeriodicTaskGenerator.new(task, date_from: date_from, date_to: date_to).generate!
    end

    # Отдаём непериодические задачи (и сгенерированных детей) за промежуток
    tasks = Task.non_periodic.where(date: date_from..date_to).includes(:tags, :children)

    render json: TaskSerializer.new(tasks).serializable_hash
  end

  # POST /tasks
  def create
    task = Task.new(task_params)

    if task.save
      render json: TaskSerializer.new(task).serializable_hash, status: :created
    else
      render json: { errors: task.errors.full_messages }, status: :unprocessable_entity
    end
  end

  # PATCH/PUT /tasks/:id
  def update
    if @task.update(task_params)
      render json: TaskSerializer.new(@task).serializable_hash
    else
      render json: { errors: @task.errors.full_messages }, status: :unprocessable_entity
    end
  end

  # DELETE /tasks/:id
  def destroy
    @task.destroy!
    head :no_content
  end

  private

  def set_task
    @task = Task.find(params[:id])
  end

  def task_params
    params.require(:task).permit(
      :name,
      :description,
      :status,
      :date,
      :periodic_type,
      :periodic_number,
      :parent_id,
      tag_ids: []
    )
  end
end
