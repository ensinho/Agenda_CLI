defmodule AgendaCli.Store do
  @contacts_file "contacts.json"

  alias AgendaCli.Contacts

  def load do
    case File.read(contacts_file()) do
      {:ok, content} ->
        case Jason.decode(content) do
          {:ok, contacts} when is_list(contacts) -> Enum.map(contacts, &Contacts.from_map/1)
          _ -> []
        end

      _ ->
        []
    end
  end

  def save(contacts) do
    contacts
    |> Jason.encode!(pretty: true)
    |> then(&File.write(contacts_file(), &1))
  end

  defp contacts_file do
    Application.get_env(:agenda_cli, :contacts_file, @contacts_file)
  end
end
