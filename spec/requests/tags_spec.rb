require "swagger_helper"

RSpec.describe "Tags API", type: :request do
  path "/tags" do
    get "Список всех тегов" do
      tags "Tags"
      produces "application/json"

      response "200", "OK" do
        schema type: :object,
               properties: {
                 data: {
                   type: :array,
                   items: {
                     type: :object,
                     properties: {
                       id: { type: :string },
                       type: { type: :string },
                       attributes: {
                         type: :object,
                         properties: {
                           name: { type: :string },
                           immutable: { type: :boolean },
                           created_at: { type: :string, format: "date-time" },
                           updated_at: { type: :string, format: "date-time" }
                         }
                       }
                     }
                   }
                 }
               }

        run_test!
      end
    end

    post "Создать тег" do
      tags "Tags"
      consumes "application/json"
      produces "application/json"

      parameter name: :tag, in: :body, schema: {
        type: :object,
        properties: {
          tag: {
            type: :object,
            properties: {
              name: { type: :string, example: "ruby" },
              immutable: { type: :boolean, example: false }
            },
            required: [ "name" ]
          }
        }
      }

      response "201", "Created" do
        let(:tag) { { tag: { name: "ruby", immutable: false } } }
        run_test!
      end

      response "422", "Unprocessable Entity" do
        let(:tag) { { tag: { name: nil } } }
        run_test!
      end
    end
  end

  path "/tags/{id}" do
    parameter name: :id, in: :path, type: :string

    get "Показать тег" do
      tags "Tags"
      produces "application/json"

      response "200", "OK" do
        let(:id) { create(:tag).id }
        run_test!
      end

      response "404", "Not Found" do
        let(:id) { "nonexistent" }
        run_test!
      end
    end

    patch "Обновить тег" do
      tags "Tags"
      consumes "application/json"
      produces "application/json"

      parameter name: :tag, in: :body, schema: {
        type: :object,
        properties: {
          tag: {
            type: :object,
            properties: {
              name: { type: :string, example: "ruby on rails" },
              immutable: { type: :boolean, example: true }
            }
          }
        }
      }

      response "200", "OK" do
        let(:id) { create(:tag, immutable: false).id }
        let(:tag) { { tag: { name: "updated" } } }
        run_test!
      end

      response "422", "Unprocessable Entity (immutable)" do
        let(:id) { create(:tag, :immutable).id }
        let(:tag) { { tag: { name: "cannot update" } } }
        run_test!
      end

      response "404", "Not Found" do
        let(:id) { "nonexistent" }
        let(:tag) { { tag: { name: "nope" } } }
        run_test!
      end
    end

    delete "Удалить тег" do
      tags "Tags"
      produces "application/json"

      response "204", "No Content" do
        let(:id) { create(:tag, immutable: false).id }
        run_test!
      end

      response "422", "Cannot delete immutable tag" do
        let(:id) { create(:tag, :immutable).id }
        run_test!
      end

      response "404", "Not Found" do
        let(:id) { "nonexistent" }
        run_test!
      end
    end
  end
end
