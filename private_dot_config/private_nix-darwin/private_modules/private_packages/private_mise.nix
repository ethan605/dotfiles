{
  stdenv,
  lib,
  nix-update-script,
  rustPlatform,
  fetchFromGitHub,
  installShellFiles,
  coreutils,
  bash,
  darwin,
  direnv,
  git,
  pkg-config,
  aws-lc,
  openssl,
  zstd,
  cmake,
  cacert,
  tzdata,
  python3,
  usage,
  testers,
  runCommand,
  jq,
  writableTmpDirAsHomeHook,
}:

rustPlatform.buildRustPackage (finalAttrs: {
  pname = "mise";
  version = "2026.12.16";

  src = fetchFromGitHub {
    owner = "jdx";
    repo = "mise";
    tag = "v${finalAttrs.version}";
    hash = "sha256-y70W2a5ivXA+7+8tnHTsIngDijVsiyc7zeACR4Q1rVw=";
  };

  cargoHash = "sha256-bthArw7uEBswBODHHtWHCbP+XW+VdoDjviE4ljK+kHQ=";

  nativeBuildInputs = [
    cmake
    installShellFiles
    pkg-config
  ];

  buildInputs = [
    aws-lc
    zstd
    openssl
  ];

  postPatch = ''
    patchShebangs --build \
      ./test/data/plugins/**/bin/* \
      ./src/fake_asdf.rs \
      ./src/cli/generate/git_pre_commit.rs \
      ./src/cli/generate/snapshots/*.snap

    substituteInPlace ./src/testing.rs \
      --replace-fail '/usr/bin/env bash' '${lib.getExe bash}'

    substituteInPlace ./crates/mise-util/src/git.rs \
      --replace-fail '"git"' '"${lib.getExe git}"'

    substituteInPlace ./crates/mise-util/src/env_diff.rs \
      --replace-fail '"bash"' '"${lib.getExe bash}"'

    substituteInPlace ./src/cli/direnv/exec.rs \
      --replace-fail '"env"' '"${lib.getExe' coreutils "env"}"' \
      --replace-fail 'cmd!("direnv"' 'cmd!("${lib.getExe direnv}"'

    # tests spawn helpers with PATH=/usr/bin:/bin, which is near-empty here
    substituteInPlace ./crates/mise-util/src/cmd/tests.rs \
      --replace-fail '.env("PATH", "/usr/bin:/bin")' '.env("PATH", "${lib.getBin coreutils}/bin:/usr/bin:/bin")'

    substituteInPlace ./crates/mise-util/src/inline_command.rs \
      --replace-fail '.env("PATH", "/usr/bin:/bin")' '.env("PATH", "${lib.getBin coreutils}/bin:/usr/bin:/bin")' \
      --replace-fail 'Command::new("/bin/sh")' 'Command::new("${lib.getExe' bash "sh"}")'

    substituteInPlace ./crates/mise-util/src/agecrypt/fixtures/age-plugin-se.py \
      --replace-fail '#!/usr/bin/env python3' '#!${lib.getExe python3}'
  ''
  # the darwin sandbox refuses /usr/bin/codesign, and sigtool only signs Mach-O
  # files, not bundles. The ad-hoc signed helper is never used at runtime
  # (MISE_NOTIFICATION_RELEASE_SIGNED=0), but its files are embedded via
  # include_bytes!, so the bundle seal must still exist.
  + lib.optionalString stdenv.hostPlatform.isDarwin ''
    substituteInPlace ./crates/mise-system/build.rs \
      --replace-fail 'Command::new("/usr/bin/codesign")' 'Command::new("${lib.getExe' darwin.sigtool "codesign"}")' \
      --replace-fail 'let signed = codesign.arg(&app).output()?;' \
        'fs::create_dir_all(contents.join("_CodeSignature"))?; fs::write(contents.join("_CodeSignature/CodeResources"), b"")?; let signed = codesign.arg(&output).output()?;'
  '';

  nativeCheckInputs = [
    cacert
    coreutils
    # gix spawns git-upload-pack by name in file:// clone tests.
    git
    python3
    rustPlatform.bindgenHook
    writableTmpDirAsHomeHook
  ]
  ++ lib.optionals stdenv.hostPlatform.isDarwin [
    # lists_every_process_on_macos compares against `ps -A`
    darwin.ps
  ];

  env = {
    # disable warnings as errors for aws-lc-sys in checkPhase
    NIX_CFLAGS_COMPILE = "-Wno-error";
    # tera date helper tests look up timezone data via TZDIR.
    TZDIR = "${tzdata}/share/zoneinfo";
    # the other profiles' 250ms slow-timeout kills tests on loaded builders
    NEXTEST_PROFILE = "ci-shared";
  };

  # the suite assumes nextest's process-per-test model: tests move or unlink
  # the process cwd, which strands later tests in a shared `cargo test` process
  useNextest = true;

  # nextest's libtest emulation takes `--skip PATTERN`, not `--skip=`
  checkFlags = [
    # last_modified will always be different in nix
    "--skip"
    "tera::tests::test_last_modified"
    # bootstrapping node-gyp through aube requires network access
    "--skip"
    "mise_binary_services_aube_node_gyp_bootstrap_trampoline"
    # we don't care about brew tests and a lot of them fails here
    "--skip"
    "system::packages::brew::cask::tests::"
    # fetching the sigstore TUF trust root requires network access
    "--skip"
    "github::sigstore::tests::test_slsa_accepts_a_rename_github_confirms"
    "--skip"
    "github::sigstore::tests::test_slsa_accepts_provenance_of_its_release"
    "--skip"
    "github::sigstore::tests::test_slsa_refuses_a_rename_github_does_not_confirm"
    "--skip"
    "github::sigstore::tests::test_slsa_rejects_provenance_of_another_release"
    "--skip"
    "github::sigstore::tests::test_slsa_rename_cannot_be_confirmed_by_a_mirror"
    # the tests below use system binaries that the Linux sandbox does not
    # provide and the darwin sandbox refuses to exec
    # the copy probe symlinks /bin/cp
    "--skip"
    "backend::spm::tests::test_inline_install_command_uses_install_environment"
    # copy sleep from /usr/bin or /bin
    "--skip"
    "toolset::running::tests::finds_a_process_by_its_executable"
    "--skip"
    "toolset::running::tests::finds_a_process_through_a_symlinked_install_path"
    "--skip"
    "toolset::running::tests::matches_whole_path_components"
    "--skip"
    "toolset::running::tests::an_executable_linked_inside_its_version_keeps_only_its_version"
    "--skip"
    "toolset::running::tests::an_executable_started_through_a_retargeted_link_keeps_only_its_version"
    "--skip"
    "toolset::running::tests::an_identity_layout_executable_keeps_only_its_version"
    # the generated wrapper uses /usr/bin/env
    "--skip"
    "backend::gem::tests::unix_wrapper_quotes_paths_with_shell_metacharacters"
    # runs the completer with PATH=/usr/bin:/bin, which needs awk
    "--skip"
    "cli::completion::shell_name_tests::a_run_completer_does_not_evaluate_the_words_it_is_given"
  ]
  ++ lib.optionals stdenv.hostPlatform.isDarwin [
    "--skip"
    "backend::nix_backend::flake::build::tests::local_build_requires_a_definite_miss_and_explicit_permission"
    "--skip"
    "backend::nix_backend::flake::run::tests::build_then_run_rechecks_program_and_ignores_modified_destination"
    "--skip"
    "backend::nix_backend::flake::run::tests::interrupt::parent_only_interrupt"
    "--skip"
    "backend::nix_backend::flake::run::tests::replay_keeps_store_leased_until_command_or_build_finishes"
    "--skip"
    "backend::nix_backend::flake::run::tests::signed_app_replays_offline_and_rejects_tampering"
    "--skip"
    "backend::nix_backend::install::tests::gc_bootstrap_never_recreates_a_missing_store"
    "--skip"
    "backend::nix_backend::install::tests::gc_receipts_survive_failed_publication_and_retire_only_the_owned_copy"
    "--skip"
    "backend::nix_backend::install::tests::standalone_retirement_excludes_collection_until_the_prefix_is_gone"
    "--skip"
    "backend::nix_backend::roots::collection::tests::automatic_cadence_is_per_store_and_never_substitutes_for_grace"
    "--skip"
    "backend::nix_backend::roots::collection::tests::automatic_rechecks_each_candidate_and_never_uses_a_skipped_scan"
    "--skip"
    "backend::nix_backend::roots::collection::tests::automatic_reclaim_amortizes_verification_but_runtime_blockers_win"
    "--skip"
    "backend::nix_backend::roots::collection::tests::automatic_requires_fresh_enrollment_and_the_same_registry"
    "--skip"
    "backend::nix_backend::roots::collection::tests::automatic_skips_busy_stores_and_protects_intervening_leases"
    "--skip"
    "backend::nix_backend::roots::collection::tests::bootstrap_only_enrolls_a_new_store_once"
    "--skip"
    "backend::nix_backend::roots::collection::tests::both_managed_roots_exclude_readers_and_uncertain_launches"
    "--skip"
    "backend::nix_backend::roots::collection::tests::external_owners_and_interrupted_launch_survive_reopen"
    "--skip"
    "backend::nix_backend::roots::collection::tests::interrupted_enrollment_only_disables_automatic_cleanup"
    "--skip"
    "backend::nix_backend::roots::collection::tests::interrupted_narinfo_save_does_not_block_cleanup"
    "--skip"
    "backend::nix_backend::roots::collection::tests::interrupted_removal_or_reservation_does_not_block_cleanup"
    "--skip"
    "backend::nix_backend::roots::collection::tests::local_prefix_still_protects_a_retired_id_and_invalid_proof_blocks_cleanup"
    "--skip"
    "backend::nix_backend::roots::collection::tests::over_budget_or_unknown_state_cannot_authorize_automatic_deletion"
    "--skip"
    "backend::nix_backend::roots::collection::tests::preview_is_read_only_and_late_use_restarts_grace"
    "--skip"
    "backend::nix_backend::roots::collection::tests::refuses_foreign_roots_and_never_bootstraps"
    "--skip"
    "backend::nix_backend::roots::collection::tests::repair_locks_without_the_receipts_cleanup_needs"
    "--skip"
    "backend::nix_backend::roots::removal::tests::confirmation_does_not_authorize_a_replacement_store"
    "--skip"
    "backend::nix_backend::roots::removal::tests::data_removal_retires_owned_stores_and_preserves_link_targets"
    "--skip"
    "backend::nix_backend::roots::removal::tests::publication_through_a_search_only_ancestor_still_locks_readable_parents"
    "--skip"
    "backend::nix_backend::roots::removal::tests::recursive_cleanup_excludes_first_managed_publication"
    "--skip"
    "backend::nix_backend::roots::removal::tests::recursive_removal_never_authorizes_another_installations_store"
    "--skip"
    "backend::nix_backend::roots::removal::tests::removal_fails_fast_when_another_command_holds_shared_locks"
    "--skip"
    "backend::nix_backend::roots::removal::tests::short_store_removal_keeps_the_data_lock_until_the_slot_is_gone"
    "--skip"
    "backend::nix_backend::roots::tests::custom_parent_aliases_must_be_trusted_throughout"
    "--skip"
    "backend::nix_backend::roots::tests::data_path_fits_exactly_or_links_to_an_owned_short_store"
    "--skip"
    "backend::nix_backend::roots::tests::evaluated_root_preserves_the_catalog_path_in_either_order"
    "--skip"
    "backend::nix_backend::roots::tests::preview_checks_the_resolved_parent_without_creating_data"
    "--skip"
    "packages::nix::tests::private_discovery_checks_every_output_and_task_paths"
    "--skip"
    "cmd::tests::a_command_does_not_share_the_record_of_an_earlier_one_under_its_pid"
    "--skip"
    "cmd::tests::a_leftover_record_signals_what_it_lists_and_not_its_pid"
    "--skip"
    "cmd::tests::a_reaped_command_is_not_signalled_by_its_pid"
    "--skip"
    "cmd::tests::a_record_is_kept_while_something_in_it_is_still_running"
    "--skip"
    "cmd::tests::a_timed_out_hash_command_takes_its_process_group_with_it"
    "--skip"
    "cmd::tests::finds_what_a_command_sharing_our_process_group_started"
    "--skip"
    "cmd::tests::only_the_recorded_processes_are_killed_once_a_pid_is_taken_over"
    "--skip"
    "cmd::tests::test_deny_process_sandbox_runs_a_dynamic_program"
    "--skip"
    "sandbox::macos::tests::test_allow_read_executes_shell_without_reading_siblings"
    "--skip"
    "sandbox::macos::tests::test_ancestor_metadata_does_not_expose_directory_contents"
    "--skip"
    "sandbox::macos::tests::test_ancestor_metadata_lets_a_nested_path_resolve"
    "--skip"
    "sandbox::macos::tests::test_deny_process_at_runtime"
    "--skip"
    "sandbox::macos::tests::test_metadata_reaches_an_allow_listed_path_through_its_symlink"
  ]
  ++ lib.optionals stdenv.hostPlatform.isLinux [
    # fake hdiutil scripts use /bin/bash, which the Linux sandbox does not provide
    "--skip"
    "file::tests::links::un_dmg_accepts_license_and_extracts_app"
    "--skip"
    "file::tests::links::un_dmg_extracts_app_without_license"
    "--skip"
    "file::tests::links::un_dmg_detaches_image_left_attached_by_interrupted_run"
    # chmods setuid, which the sandbox refuses
    "--skip"
    "system_install::tests::archive_boundary"
  ];

  # every test process resets the same fixed $HOME/cwd
  dontUseCargoParallelTests = true;

  cargoTestFlags = [
    # much of the suite moved into the mise-util workspace crate
    "--package=mise"
    "--package=mise-util"
    "--all-features"
    "--no-fail-fast"
  ];

  # HTTP tests use mock servers that bind to localhost. Without this, darwin builds fail.
  __darwinAllowLocalNetworking = true;

  postInstall = ''
    installManPage ./man/man1/mise.1

    installShellCompletion \
      --bash ./completions/mise.bash \
      --fish ./completions/mise.fish \
      --zsh ./completions/_mise

    mkdir -p $out/lib/mise
    touch $out/lib/mise/.disable-self-update
  '';

  passthru = {
    updateScript = nix-update-script {
      extraArgs = [
        # Ignore subcrate releases (fox, aqua-registry)
        "--version-regex=^v([0-9]+\\.[0-9]+\\.[0-9]+)$"
      ];
    };
    tests = {
      version = (testers.testVersion { package = finalAttrs.finalPackage; }).overrideAttrs (old: {
        nativeBuildInputs = old.nativeBuildInputs ++ [ cacert ];
      });
      usageCompat =
        # should not crash
        runCommand "mise-usage-compatibility"
          {
            nativeBuildInputs = [
              finalAttrs.finalPackage
              usage
              jq
            ];
          }
          ''
            export HOME=$(mktemp -d)

            for shl in bash fish zsh; do
              echo "testing $shl"
              usage complete-word --shell $shl --file <(mise usage)
            done

            touch $out
          '';
    };
  };

  meta = {
    homepage = "https://mise.jdx.dev";
    description = "Front-end to your dev env";
    changelog = "https://github.com/jdx/mise/blob/${finalAttrs.src.tag}/CHANGELOG.md";
    license = lib.licenses.mit;
    maintainers = with lib.maintainers; [
      konradmalik
      Br1ght0ne
    ];
    mainProgram = "mise";
  };
})
