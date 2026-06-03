class TaskSerializer
  include JSONAPI::Serializer

  attributes :id, :name, :description, :status, :date,
             :periodic_type, :periodic_number, :parent_id,
             :created_at, :updated_at

  has_many :tags
  has_many :children, serializer: TaskSerializer
  belongs_to :parent, serializer: TaskSerializer, optional: true
end
