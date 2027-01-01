defmodule Wx.Repo.Migrations.UmbrelOwner do
  use Ecto.Migration

  def change do
    # A deleted or demoted owner must never turn this back into a fresh install.
    create table(:umbrel_owner, primary_key: false) do
      add :id, :integer, primary_key: true
      add :owner_id, :text, null: false
    end
  end
end
