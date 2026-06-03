# app/services/periodic_task_generator.rb
class PeriodicTaskGenerator
  def initialize(parent, date_from:, date_to:)
    @parent = parent
    @date_from = date_from.beginning_of_day
    @date_to = date_to.end_of_day
  end

  def generate!
    return if @parent.periodic_type.blank?
    return if @parent.status == "cancelled"

    case @parent.periodic_type
    when "daily" then generate_daily
    when "monthly" then generate_monthly
    when "even" then generate_even
    when "odd" then generate_odd
    when "dates" then nil
    end
  end

  private

  def last_child_date
    @parent.children.maximum(:date)
  end

  def children_in_range_exist?
    @parent.children.where(date: @date_from..@date_to).exists?
  end

  def generate_daily
    start_date = if children_in_range_exist?
                   last_child_date + @parent.periodic_number.days
    else
                   current = @parent.date
                   current += @parent.periodic_number.days while current < @date_from
                   current
    end

    while start_date <= @date_to
      create_child(start_date)
      start_date += @parent.periodic_number.days
    end
  end

  def generate_monthly
    day = @parent.periodic_number
    current_month = @date_from.beginning_of_month

    # Если дети уже есть в промежутке, начинаем со следующего месяца после последнего
    if children_in_range_exist?
      current_month = (last_child_date + 1.month).beginning_of_month
    end

    while current_month <= @date_to
      target_date = current_month.change(day: [ day, days_in_month(current_month) ].min)
      create_child(target_date) if target_date.between?(@date_from, @date_to)
      current_month += 1.month
    end
  end

  def generate_even
    start_date = if children_in_range_exist?
                   last_child_date + 1.day
    else
                   @date_from
    end

    start_date = start_date.beginning_of_day
    while start_date <= @date_to
      create_child(start_date) if start_date.day.even?
      start_date += 1.day
    end
  end

  def generate_odd
    start_date = if children_in_range_exist?
                   last_child_date + 1.day
    else
                   @date_from
    end

    start_date = start_date.beginning_of_day
    while start_date <= @date_to
      create_child(start_date) if start_date.day.odd?
      start_date += 1.day
    end
  end

  def create_child(date)
    @parent.children.create!(
      name: @parent.name,
      description: @parent.description,
      status: "new",
      date: date.change(hour: @parent.date.hour, min: @parent.date.min, sec: @parent.date.sec),
      tag_ids: @parent.tag_ids
    )
  end

  def days_in_month(month_date)
    Date.new(month_date.year, month_date.month, -1).day
  end
end
