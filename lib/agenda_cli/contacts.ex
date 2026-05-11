defmodule AgendaCli.Contacts do
  @derive {Jason.Encoder, only: [:id, :name, :company, :phone, :email]}
  defstruct [:id, :name, :company, :phone, :email]

  def add(contacts, attrs) do
    contact = %__MODULE__{
      id: next_id(contacts),
      name: read_field(attrs, :name),
      company: read_field(attrs, :company),
      phone: read_field(attrs, :phone),
      email: read_field(attrs, :email)
    }

    [contact | contacts]
  end

  def delete(contacts, id) do
    updated = Enum.reject(contacts, fn contact -> contact.id == id end)
    {updated, length(updated) != length(contacts)}
  end

  def find_by_id(contacts, id) do
    Enum.find(contacts, fn contact -> contact.id == id end)
  end

  def edit(contacts, id, attrs) do
    found? = Enum.any?(contacts, fn contact -> contact.id == id end)

    updated =
      Enum.map(contacts, fn contact ->
        if contact.id == id do
          struct(contact, %{
            name: read_field(attrs, :name) || contact.name,
            company: read_field(attrs, :company) || contact.company,
            phone: read_field(attrs, :phone) || contact.phone,
            email: read_field(attrs, :email) || contact.email
          })
        else
          contact
        end
      end)

    {updated, found?}
  end

  def search(contacts, {field, term}) do
    value = String.downcase(term)

    Enum.filter(contacts, fn contact ->
      contact
      |> Map.get(field, "")
      |> to_string()
      |> String.downcase()
      |> String.contains?(value)
    end)
  end

  def from_map(contact) when is_map(contact) do
    %__MODULE__{
      id: parse_id(Map.get(contact, :id) || Map.get(contact, "id")),
      name: read_field(contact, :name),
      company: read_field(contact, :company),
      phone: read_field(contact, :phone),
      email: read_field(contact, :email)
    }
  end

  defp next_id(_contacts) do
    :os.system_time(:millisecond)
  end

  defp parse_id(value) do
    case value do
      id when is_integer(id) -> id
      id when is_binary(id) ->
        case Integer.parse(id) do
          {parsed, ""} -> parsed
          _ -> nil
        end

      _ ->
        nil
    end
  end

  defp read_field(contact, key) do
    Map.get(contact, key) || Map.get(contact, Atom.to_string(key))
  end
end
