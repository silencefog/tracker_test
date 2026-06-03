class TagSerializer
  include JSONAPI::Serializer

  attributes :id, :name, :immutable, :created_at, :updated_at

  has_many :tasks
end
