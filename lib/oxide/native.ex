defmodule Oxide.Native.Build do
  @moduledoc false

  @targets ~w(
    aarch64-apple-darwin
    aarch64-unknown-linux-gnu
    x86_64-apple-darwin
    x86_64-unknown-linux-gnu
    x86_64-unknown-linux-musl
  )

  def targets, do: @targets

  def force_build?(env_value, config_value, target \\ current_target()) do
    env_value in ["1", "true"] or config_value == true or target not in @targets
  end

  def ensure_rustler_available!(force_build?, rustler_loaded? \\ Code.ensure_loaded?(Rustler))
  def ensure_rustler_available!(false, _rustler_loaded?), do: :ok

  def ensure_rustler_available!(true, rustler_loaded?) do
    unless rustler_loaded? do
      raise """
      Oxide needs to compile its Rust NIF from source, but Rustler is not available.

      Add Rustler to your application's dependencies:

          {:rustler, "~> 0.36 or ~> 0.37", optional: true}

      Then run:

          mix deps.get
          mix deps.compile oxide_ex --force
      """
    end

    :ok
  end

  defp current_target do
    case RustlerPrecompiled.target() do
      {:ok, "nif-" <> target} ->
        target
        |> String.split("-", parts: 2)
        |> List.last()

      {:error, _reason} ->
        nil
    end
  end
end

defmodule Oxide.Native do
  @moduledoc false

  version = Mix.Project.config()[:version]

  force_build? =
    Oxide.Native.Build.force_build?(
      System.get_env("OXIDE_EX_BUILD"),
      Application.compile_env(:rustler_precompiled, [:force_build, :oxide_ex], false)
    )

  Oxide.Native.Build.ensure_rustler_available!(force_build?)

  use RustlerPrecompiled,
    otp_app: :oxide_ex,
    crate: "oxide_ex_nif",
    base_url: "https://github.com/elixir-volt/oxide_ex/releases/download/v#{version}",
    force_build: force_build?,
    targets: Oxide.Native.Build.targets(),
    version: version

  @spec new_scanner(list()) :: reference()
  def new_scanner(_sources), do: :erlang.nif_error(:nif_not_loaded)

  @spec scan(reference()) :: [String.t()]
  def scan(_scanner), do: :erlang.nif_error(:nif_not_loaded)

  @spec scan_files(reference(), list()) :: [String.t()]
  def scan_files(_scanner, _changed), do: :erlang.nif_error(:nif_not_loaded)

  @spec get_candidates(String.t(), String.t()) :: list()
  def get_candidates(_content, _extension), do: :erlang.nif_error(:nif_not_loaded)

  @spec get_files(reference()) :: [String.t()]
  def get_files(_scanner), do: :erlang.nif_error(:nif_not_loaded)

  @spec get_globs(reference()) :: list()
  def get_globs(_scanner), do: :erlang.nif_error(:nif_not_loaded)
end
