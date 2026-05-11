defmodule AgendaCli do
  alias AgendaCli.Contacts
  alias AgendaCli.Store

  @valid_fields ["name", "company", "phone", "email"]

  def main(_args) do
    contacts = Store.load()
    IO.puts("Agenda CLI iniciada. Digite um comando ou 'exit'.")
    executar_loop(contacts)
  end

  defp executar_loop(contacts) do
    case IO.gets("agenda> ") do
      nil ->
        :ok

      line ->
        input = String.trim(line)
        {next_contacts, should_continue} = tratar_comando(input, contacts)

        if should_continue do
          executar_loop(next_contacts)
        else
          :ok
        end
    end
  end

  defp tratar_comando("", contacts), do: {contacts, true}

  defp tratar_comando("exit", contacts) do
    IO.puts("Encerrando...")
    {contacts, false}
  end

  defp tratar_comando("list", contacts) do
    imprimir_contatos(contacts)
    {contacts, true}
  end

  defp tratar_comando("show " <> rest, contacts) do
    case parsear_id(rest) do
      {:ok, id} ->
        case Contacts.find_by_id(contacts, id) do
          nil -> IO.puts("Contato nao encontrado.")
          contact -> imprimir_contato(contact)
        end

      :error ->
        IO.puts("Uso: show <id>")
    end

    {contacts, true}
  end

  defp tratar_comando("del " <> rest, contacts) do
    case parsear_id(rest) do
      {:ok, id} ->
        {updated, found?} = Contacts.delete(contacts, id)

        if found? do
          Store.save(updated)
          IO.puts("Contato removido.")
          {updated, true}
        else
          IO.puts("Contato nao encontrado.")
          {contacts, true}
        end

      :error ->
        IO.puts("Uso: del <id>")
        {contacts, true}
    end
  end

  defp tratar_comando("add " <> rest, contacts) do
    tokens = String.split(rest, ~r/\s+/, trim: true)

    case parsear_campos(tokens, @valid_fields) do
      {:ok, attrs} ->
        case validar_adicao(attrs) do
          :ok ->
            updated = Contacts.add(contacts, attrs)
            Store.save(updated)
            IO.puts("Contato adicionado.")
            {updated, true}

          {:error, message} ->
            IO.puts(message)
            {contacts, true}
        end

      {:error, message} ->
        IO.puts(message)
        {contacts, true}
    end
  end

  defp tratar_comando("search " <> rest, contacts) do
    tokens = String.split(rest, ~r/\s+/, trim: true)

    case parsear_busca(tokens) do
      {:ok, {field, term}} ->
        results = Contacts.search(contacts, {field, term})
        imprimir_contatos(results)

      {:error, message} ->
        IO.puts(message)
    end

    {contacts, true}
  end

  defp tratar_comando("edit " <> rest, contacts) do
    tokens = String.split(rest, ~r/\s+/, trim: true)

    case tokens do
      [id_token | field_tokens] ->
        with {:ok, id} <- parsear_id(id_token),
             {:ok, attrs} <- parsear_campos(field_tokens, @valid_fields),
             :ok <- validar_edicao(attrs) do
          {updated, found?} = Contacts.edit(contacts, id, attrs)

          if found? do
            Store.save(updated)
            IO.puts("Contato atualizado.")
            {updated, true}
          else
            IO.puts("Contato nao encontrado.")
            {contacts, true}
          end
        else
          :error ->
            IO.puts("Uso: edit <id> --campo valor")
            {contacts, true}

          {:error, message} ->
            IO.puts(message)
            {contacts, true}
        end

      _ ->
        IO.puts("Uso: edit <id> --campo valor")
        {contacts, true}
    end
  end

  defp tratar_comando(_input, contacts) do
    IO.puts("Comando invalido.")
    {contacts, true}
  end

  def parsear_busca(tokens) do
    with {:ok, attrs} <- parsear_campos(tokens, ["name", "phone", "email"]),
         1 <- map_size(attrs) do
      [{field, term}] = Map.to_list(attrs)
      {:ok, {String.to_atom(field), term}}
    else
      0 -> {:error, "Uso: search --name valor | --phone valor | --email valor"}
      _ -> {:error, "No search, use apenas uma flag por vez."}
    end
  end

  defp parsear_campos(tokens, allowed_fields) do
    parsear_campos(tokens, allowed_fields, nil, [], %{})
  end

  defp parsear_campos([], _allowed, nil, [], result), do: {:ok, result}

  defp parsear_campos([], _allowed, nil, _current_words, _result) do
    {:error, "Flag sem valor."}
  end

  defp parsear_campos([], allowed, current_field, current_words, result) do
    consolidar_campo(allowed, current_field, current_words, result)
  end

  defp parsear_campos(["--" <> field | rest], allowed, nil, [], result) do
    parsear_campos(rest, allowed, field, [], result)
  end

  defp parsear_campos(["--" <> field | rest], allowed, current_field, current_words, result) do
    case consolidar_campo(allowed, current_field, current_words, result) do
      {:ok, new_result} -> parsear_campos(rest, allowed, field, [], new_result)
      {:error, _} = error -> error
    end
  end

  defp parsear_campos([word | rest], allowed, current_field, current_words, result) do
    parsear_campos(rest, allowed, current_field, current_words ++ [word], result)
  end

  defp consolidar_campo(_allowed, nil, [], result), do: {:ok, result}

  defp consolidar_campo(_allowed, _field, [], _result) do
    {:error, "Flag sem valor."}
  end

  defp consolidar_campo(allowed, field, words, result) do
    if field in allowed do
      value = words |> Enum.join(" ") |> String.trim()
      {:ok, Map.put(result, field, value)}
    else
      {:error, "Flag invalida: --#{field}"}
    end
  end

  defp parsear_id(text) do
    case Integer.parse(String.trim(text)) do
      {id, ""} -> {:ok, id}
      _ -> :error
    end
  end

  defp validar_adicao(attrs) do
    required = ["name", "company", "phone", "email"]

    case Enum.find(required, fn field -> vazio?(Map.get(attrs, field, "")) end) do
      nil ->
        validar_telefone_e_email(attrs)

      missing ->
        {:error, "Campo obrigatorio faltando: #{missing}"}
    end
  end

  defp validar_edicao(attrs) do
    if map_size(attrs) == 0 do
      {:error, "Informe pelo menos um campo para editar."}
    else
      validar_telefone_e_email(attrs)
    end
  end

  defp validar_telefone_e_email(attrs) do
    phone_ok =
      case Map.fetch(attrs, "phone") do
        :error -> true
        {:ok, phone} -> Regex.match?(~r/^\d+$/, phone)
      end

    email_ok =
      case Map.fetch(attrs, "email") do
        :error -> true
        {:ok, email} -> Regex.match?(~r/^[^\s]+@[^\s]+\.[^\s]+$/, email)
      end

    cond do
      not phone_ok -> {:error, "Telefone invalido. Use apenas numeros."}
      not email_ok -> {:error, "Email invalido."}
      true -> :ok
    end
  end

  defp vazio?(text), do: String.trim(text) == ""

  defp imprimir_contatos([]), do: IO.puts("Nenhum contato encontrado.")

  defp imprimir_contatos(contacts) do
    Enum.each(contacts, fn contact ->
      IO.puts(
        "#{contact.id} | #{contact.name} | #{contact.company} | #{contact.phone} | #{contact.email}"
      )
    end)
  end

  defp imprimir_contato(contact) do
    IO.puts("id: #{contact.id}")
    IO.puts("name: #{contact.name}")
    IO.puts("company: #{contact.company}")
    IO.puts("phone: #{contact.phone}")
    IO.puts("email: #{contact.email}")
  end
end
