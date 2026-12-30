defmodule FlagCheck do
  def run!(cmd, args, dir) do
    case System.cmd(cmd, args, cd: dir) do
      {text, 0} -> text
      {text, status} -> raise "#{cmd} failed (#{status}) #{text}"
    end
  end

  def check!(dir) do
    src = __DIR__
    kt = Path.expand("../../client/android/src/org/amnezia/vpn", src)
    activity = File.read!(Path.join(kt, "AmneziaActivity.kt"))
    # Regression guard for the single-line log statements changed here.
    for line <- String.split(activity, "\n") do
      if line =~ ~r/Log\.[vdiew]\(TAG,.*\$\{?(intent|event|error|e|uri|path|fileName|vpnConfig)\b/ do
        raise "Review sensitive Android log interpolation"
      end
    end
    File.cp!(Path.join(src, "cases.ml"), Path.join(dir, "cases.ml"))
    cases = run!("ocaml", ["cases.ml"], dir)
    File.write!(Path.join(dir, "cases"), cases)
    policy = Path.expand("../../common/flag_policy", src)
    File.cp!(Path.join(src, "reference.adb"), Path.join(dir, "reference.adb"))
    for file <- ["flag_policy.ads", "emit_limits.adb", "generate.ml"] do
      File.cp!(Path.join(policy, file), Path.join(dir, file))
    end
    run!("gnatmake", ["-q", "-gnat2022", "-gnato", "emit_limits.adb"], dir)
    File.write!(Path.join(dir, "limits"), run!(Path.join(dir, "emit_limits"), [], dir))
    run!("ocaml", ["generate.ml"], dir)
    header = Path.expand("../../client/ui/controllers/flagLimits.h", src)
    android = Path.join(kt, "FlagLimits.kt")
    read = fn path -> File.read!(path) |> String.replace("\r\n", "\n") end
    cpp = read.(Path.join(dir, "flagLimits.h"))
    block = read.(Path.join(dir, "limits.kt"))
    pattern = ~r/^    const val MAX_BYTES.*?^            width [^\n]*\n/ms
    current = read.(android)
    unless Regex.match?(pattern, current), do: raise("Missing Kotlin policy block")
    kotlin = Regex.replace(pattern, current, block)
    if "--generate" in System.argv() do
      File.write!(header, cpp)
      File.write!(android, kotlin)
    end
    unless read.(header) == cpp and read.(android) == kotlin do
      raise "Client policy drift. Run with --generate and review the diff."
    end
    run!("gnatmake", ["-q", "-gnat2022", "-gnata", "-gnato", "reference.adb"], dir)
    expected = run!(Path.join(dir, "reference"), ["cases"], dir)
    if length(String.split(expected, "\n", trim: true)) != 1152, do: raise("Incomplete reference")
    if "--reference" in System.argv() do
      [file] = System.argv() |> Enum.drop_while(&(&1 != "--reference")) |> tl()
      File.write!(file, expected)
    else
      compare!(dir, src, kt, expected)
    end
  end

  defp compare!(dir, src, kt, expected) do
    run!("c++", ["-std=c++17", Path.join(src, "check.cpp"), "-o", "desktop"], dir)
    run!("kotlinc", [Path.join(kt, "FlagLimits.kt"), Path.join(src, "Check.kt"),
                     "-include-runtime", "-d", "android.jar"], dir)
    for {name, cmd, args} <- [{"Windows", Path.join(dir, "desktop"), ["cases"]},
                               {"Android", "java", ["-jar", "android.jar", "cases"]}] do
      actual = run!(cmd, args, dir)
      if actual != expected, do: raise("#{name} disagrees with the SPARK model")
      IO.puts("#{name} passed 1152 cases")
    end
    if "--verify" in System.argv() do
      File.write!(Path.join(dir, "policy.gpr"), "project Policy is end Policy;")
      run!("gnatprove", ["-P", "policy.gpr", "-u", "flag_policy.ads", "--mode=prove", "--checks-as-errors=on"], dir)
      run!("fstar.exe", [Path.join(src, "FlagBuffer.fst")], dir)
      IO.puts("Model checks passed")
    end
  end
end

dir = Path.join(System.tmp_dir!(), "alz-flags-" <> Base.url_encode64(:crypto.strong_rand_bytes(12)))
File.mkdir!(dir)
try do
  FlagCheck.check!(dir)
after
  File.rm_rf!(dir)
end
