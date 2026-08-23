class Item
  include ActiveModel::Model

  ITEMS = [
    { id: 1, name: "Item 1" },
    { id: 2, name: "Item 2" }
  ]

  attr_accessor :id, :name

  validates :name, presence: true, length: { minimum: 3 }

  def self.find(id)
    found = ITEMS.find { |item| item[:id] == id.to_i }
    raise NotFoundError.new(status: 404, detail: "No item with id #{id}") unless found

    new(**found)
  end

  def attributes
    { id: id, name: name }
  end

  class NotFoundError < ActionController::ProblemDetails::Error; end
end
