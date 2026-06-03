require "swagger_helper"

RSpec.describe "Tasks API", type: :request do
  path "/tasks" do
    get "Список задач за промежуток дат" do
      tags "Tasks"
      produces "application/json"
      description "Генерирует периодические задачи и возвращает непериодические за указанный промежуток"

      parameter name: :date_from, in: :query, type: :string, format: "date-time",
                description: "Начало промежутка", example: "2026-11-01T00:00:00Z"
      parameter name: :date_to, in: :query, type: :string, format: "date-time",
                description: "Конец промежутка", example: "2026-11-30T23:59:59Z"

      response "200", "OK" do
        before do
          create_list(:task, 3)
        end

        let(:date_from) { Time.current.beginning_of_month.iso8601 }
        let(:date_to) { Time.current.end_of_month.iso8601 }

        run_test!
      end
    end

    post "Создать задачу" do
      tags "Tasks"
      consumes "application/json"
      produces "application/json"

      parameter name: :task, in: :body, schema: {
        type: :object,
        properties: {
          task: {
            type: :object,
            properties: {
              name: { type: :string, example: "Learn Rails" },
              description: { type: :string, example: "Complete the tutorial" },
              status: { type: :string, example: "new", enum: Task::STATUSES },
              date: { type: :string, format: "date-time", example: "2026-11-26T10:00:00Z" },
              periodic_type: { type: :string, nullable: true, example: "daily", enum: Task::PERIODIC_TYPES },
              periodic_number: { type: :integer, nullable: true, example: 1 },
              parent_id: { type: :integer, nullable: true, example: nil },
              tag_ids: { type: :array, items: { type: :integer }, example: [ 1, 2 ] }
            },
            required: %w[name description status date]
          }
        }
      }

      response "201", "Created" do
        let(:task) do
          {
            task: {
              name: "Learn Rails",
              description: "Complete the tutorial",
              status: "new",
              date: Time.current.iso8601
            }
          }
        end
        run_test!
      end

      response "422", "Unprocessable Entity" do
        let(:task) { { task: { name: nil, description: nil, status: nil, date: nil } } }
        run_test!
      end
    end
  end

  path "/tasks/{id}" do
    parameter name: :id, in: :path, type: :string

    get "Показать задачу" do
      tags "Tasks"
      produces "application/json"

      response "200", "OK" do
        let(:id) { create(:task).id }
        run_test!
      end

      response "404", "Not Found" do
        let(:id) { "nonexistent" }
        run_test!
      end
    end

    patch "Обновить задачу" do
      tags "Tasks"
      consumes "application/json"
      produces "application/json"

      parameter name: :task, in: :body, schema: {
        type: :object,
        properties: {
          task: {
            type: :object,
            properties: {
              name: { type: :string },
              description: { type: :string },
              status: { type: :string, enum: Task::STATUSES },
              date: { type: :string, format: "date-time" },
              periodic_type: { type: :string, nullable: true, enum: Task::PERIODIC_TYPES },
              periodic_number: { type: :integer, nullable: true },
              parent_id: { type: :integer, nullable: true },
              tag_ids: { type: :array, items: { type: :integer } }
            }
          }
        }
      }

      response "200", "OK" do
        let(:id) { create(:task).id }
        let(:task) { { task: { status: "completed" } } }
        run_test!
      end

      response "422", "Unprocessable Entity" do
        let(:id) { create(:task).id }
        let(:task) { { task: { status: "invalid" } } }
        run_test!
      end

      response "404", "Not Found" do
        let(:id) { "nonexistent" }
        let(:task) { { task: { name: "nope" } } }
        run_test!
      end
    end

    delete "Удалить задачу" do
      tags "Tasks"
      produces "application/json"

      response "204", "No Content" do
        let(:id) { create(:task).id }
        run_test!
      end

      response "404", "Not Found" do
        let(:id) { "nonexistent" }
        run_test!
      end
    end
  end
end
