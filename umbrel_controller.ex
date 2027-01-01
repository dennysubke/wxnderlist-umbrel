defmodule WxWeb.UmbrelController do
  @moduledoc """
  Set up a fresh installation and let its original administrator return without SMTP.
  Everything else uses the normal Wxnderlist sign-in routes.
  """
  use WxWeb, :controller
  alias Wx.{Accounts, People, Repo, SelfHosted, SignIn}

  def index(conn, _params) do
    cond do
      conn.assigns[:current_user] -> redirect(conn, to: "/app")
      enabled?() -> form(conn)
      true -> redirect(conn, to: "/sign_in")
    end
  end

  def create(conn, _params) do
    # Read credentials from the POST body only. The normal browser pipeline
    # verifies the CSRF token before this action runs.
    with true <- enabled?() and is_nil(conn.assigns[:current_user]),
         :ok <- Wx.Rates.check(:sign_in_link, network: WxWeb.ClientIP.from_conn(conn)),
         %{"password" => password, "email" => email} = body <- conn.body_params,
         true <- is_binary(email) and byte_size(email) <= 320,
         true <- is_binary(password) and byte_size(password) <= 256,
         true <- Plug.Crypto.secure_compare(System.fetch_env!("UMBREL_APP_PASSWORD"), password),
         name when is_binary(name) and byte_size(name) <= 256 <- Map.get(body, "name", ""),
         {:ok, session} <- open(SignIn.normalize(email), String.trim(name), WxWeb.Browser.name(conn)) do
      WxWeb.Auth.sign_in(conn, session.token, nil, new_user: session.new_user)
    else
      {:error, {:rate_limited, _, _}} ->
        form(put_status(conn, 429), "Too many attempts. Please try again later.")

      _ ->
        form(put_status(conn, 403), "Check your email and the app password in Umbrel.")
    end
  end

  defp enabled? do
    SelfHosted.on?() and byte_size(System.get_env("UMBREL_APP_PASSWORD", "")) >= 12
  end

  defp owner do
    case Repo.query!("SELECT owner_id FROM umbrel_owner WHERE id = 1").rows do
      [[id]] -> id
      [] -> nil
    end
  end

  defp empty?, do: is_nil(owner()) and not Repo.exists?(Wx.User)

  defp open(email, name, device) do
    Repo.transaction(fn ->
      # Serialize concurrent submissions, including double clicks on first boot.
      Repo.query!("SELECT pg_advisory_xact_lock(1748001753)")
      with {:ok, id, url} <- authorize(email, name),
           "/sign_in/" <> link <- URI.parse(url).path,
           {:ok, %{user: %{id: ^id} = user} = session} <- SignIn.finish_link(link, device: device),
           true <- People.admin?(user) do
        session
      else
        _ -> Repo.rollback(:denied)
      end
    end)
  end

  defp authorize(email, name) do
    if empty?() do
      with true <- name != "",
           {:ok, %{person: user, link: url}} <- People.add(:command_line, email, name, admin: true) do
        Repo.query!("INSERT INTO umbrel_owner (id, owner_id) VALUES (1, $1)", [to_string(user.id)])
        {:ok, user.id, url}
      end
    else
      # Never claim an existing database or transfer access to another admin.
      with %Wx.User{} = user <- Accounts.get_user_by_email(email),
           true <- owner() == to_string(user.id) and People.admin?(user),
           {:ok, url} <- SignIn.link_for(email) do
        {:ok, user.id, url}
      end
    end
  end

  defp form(conn, error \\ nil) do
    conn
    |> put_resp_header("cache-control", "no-store")
    |> put_layout(false)
    |> put_view(html: WxWeb.UmbrelHTML)
    |> render(:index, first: empty?(), error: error)
  end
end

defmodule WxWeb.UmbrelHTML do
  use WxWeb, :html

  def index(assigns) do
    ~H"""
    <style phx-no-curly-interpolation>
      @font-face {font-family:WXRound;src:url('/fonts/wx-rounded.woff2') format('woff2');font-weight:400 800}
      body:has(#wx-owner) {background:#f2f2f2;color:#2a2722;overflow:auto}
      #wx-owner {display:grid;place-items:center;min-height:100svh;padding:20px;font:500 16px/1.45 WXRound,system-ui,sans-serif}
      #wx-owner section {width:min(418px,100%);padding:clamp(22px,6vw,36px);background:white;box-shadow:0 12px 50px #39260d12;border-radius:32px}
      #wx-owner img {width:74px;margin:0 auto 16px}
      #wx-owner h1 {font-size:35px;font-weight:745;letter-spacing:-.03em;line-height:1.04;text-align:center}
      #wx-owner p {text-align:center;color:#625f5a;margin:12px 0 24px;text-wrap:pretty}
      #wx-owner label {display:block;font-weight:650;font-size:15px;margin:13px 0}
      #wx-owner input,#wx-owner button {display:block;width:100%;border-radius:14px;font:500 16px WXRound,system-ui,sans-serif;padding:13px 15px}
      #wx-owner input {margin-top:5px;border:1px solid #dedbd6;background:#faf9f8;color:#2a2722}
      #wx-owner button {margin:21px 0 0;background:#d92919;color:white;cursor:pointer;font-weight:700}
      #wx-owner :focus-visible {outline:3px solid #e62e1e;outline-offset:3px}
      #wx-owner a {display:block;text-align:center;margin-top:18px;text-decoration:underline;text-underline-offset:3px}
      #wx-owner p[role=alert] {color:#b22516;font-size:15px;margin-bottom:12px}
    </style>
    <main id="wx-owner">
      <section>
        <img src="/icon-192.png" alt="" />
        <h1>{if @first, do: "Set up Wxnderlist", else: "Wxnderlist"}</h1>
        <p :if={@first}>Create the first administrator using the app password shown in Umbrel. No email will be sent.</p>
        <p :if={!@first}>Sign in as the original administrator with the app password shown in Umbrel.</p>
        <form action="/umbrel" method="post">
          <input type="hidden" name="_csrf_token" value={get_csrf_token()} />
          <label :if={@first}>Your name<input name="name" autocomplete="name" maxlength="60" required /></label>
          <label>Email<input type="email" name="email" autocomplete="username" maxlength="254" required /></label>
          <label>App password<input type="password" name="password" autocomplete="current-password" maxlength="256" required /></label>
          <p :if={@error} role="alert">{@error}</p>
          <button type="submit">{if @first, do: "Create administrator", else: "Sign in"}</button>
        </form>
        <a :if={!@first} href="/sign_in">Sign in with a code or email</a>
      </section>
    </main>
    """
  end
end
