defmodule GalleryFixture do
  alias Wx.Api.Router

  def post(user, kind, data) do
    {:ok, %{object: object}} = Router.call("POST", kind, Map.put(data, "id", Wx.UUIDv7.generate()), user)
    object
  end

  def list(user, title, rows) do
    list = post(user, "lists", %{"title" => title})
    for {title, flags} <- rows do
      post(user, "tasks", Map.merge(%{"list_id" => list.id, "title" => title}, flags))
    end
    list
  end

  def share(user, guest, list) do
    m = post(user, "list_memberships", %{"list_id" => list.id, "email" => guest.email, "role" => "editor"})
    {:ok, _} = Wx.Web.update(guest, Wx.ListMembership, "list_memberships", m.id, %{"status" => "accepted"})
  end

  def page(user, task, text, rows) do
    {blocks, _} = Enum.map_reduce(rows, nil, fn {title, done}, prev ->
      pos = Wx.FractionalIndex.key_between!(prev, nil)
      sub = post(user, "subtasks", %{"task_id" => task.id, "title" => title, "completed" => done, "position" => pos})
      {Wx.PageBlocks.block("subtask", sub.id), pos}
    end)
    {:ok, _} = Wx.Pages.create(user, task.id, [Wx.PageBlocks.text_block(text) | blocks])
  end

  def run do
    alex = Wx.Accounts.get_user_by_email("alex@example.com")
    {:ok, %{person: bea}} = Wx.People.add(:command_line, "bea@example.com", "Bea Quinn")
    {:ok, %{person: sam}} = Wx.People.add(:command_line, "sam@example.com", "Sam Ellis")
    if welcome = Enum.find(Wx.Repo.all(Wx.List), &String.starts_with?(&1.title, "Welcome")) do
      {:ok, _} = Wx.Web.update(alex, Wx.List, "lists", welcome.id, %{"title" => "Welcome"})
    end
    today = %{"due_date" => Date.to_iso8601(Date.utc_today())}
    tomorrow = %{"due_date" => Date.to_iso8601(Date.add(Date.utc_today(), 1))}
    star = %{"starred" => true}
    home = list(alex, "🏡 Home", [
      {"Water the plants", Map.merge(today, star)}, {"Fold the laundry", %{}}, {"Hang the prints", today},
      {"Fix the doorbell", %{}}, {"Sort recycling", %{}}, {"Wash towels", tomorrow},
      {"Get paint samples", %{"completed" => true}}])
    pizza = list(alex, "🍕 Pizza night", [
      {"Make the dough", Map.merge(today, star)}, {"Buy burrata", %{}}, {"Chill the drinks", %{}},
      {"Pick fresh basil", %{}}, {"Set the table", %{}}, {"Put on a playlist", %{}},
      {"Find the pizza stone", %{"completed" => true}}])
    garden = list(alex, "🌿 Garden", [
      {"Plant the mint", star}, {"Pick tomatoes", today}, {"Trim the hedge", %{}},
      {"Fill the birdbath", %{}}, {"Sow sunflowers", %{}}, {"Clean the tools", %{}},
      {"Buy compost", %{"completed" => true}}])
    trip = list(alex, "🚲 Coast ride", [])
    share(alex, bea, trip)
    share(alex, sam, trip)
    share(alex, bea, pizza)
    for {title, person, flags} <- [
      {"Map the coastal route", sam, star},
      {"Pack the picnic", bea, Map.merge(today, star)},
      {"Check the bikes", alex, today},
      {"Get ferry tickets", sam, %{}},
      {"Charge the camera", alex, %{}},
      {"Bring a picnic blanket", bea, %{}},
      {"Book the cottage", alex, %{"completed" => true}}
    ] do
      t = post(alex, "tasks", Map.merge(%{"list_id" => trip.id, "title" => title, "assignee_id" => person.id}, flags))
      if title == "Pack the picnic" do
        page(alex, t, "Meet at the pier at noon. Bring enough for six.", [
          {"Make sourdough sandwiches", true}, {"Slice the watermelon", false}, {"Fill the water bottles", false}])
        post(sam, "comments", %{"task_id" => t.id, "text" => "I’ll bring the cooler!"})
        post(bea, "comments", %{"task_id" => t.id, "text" => "Perfect. I’ll pack the lemonade."})
      end
    end
    _books = list(alex, "📚 Reading list", [{"The Wind in the Willows", %{}}, {"The Secret Garden", %{}}])
    _music = list(alex, "🎸 Band practice", [{"Tune the guitar", today}, {"Print the set list", tomorrow}])
    [home.id, pizza.id, garden.id, trip.id]
  end
end
GalleryFixture.run()
