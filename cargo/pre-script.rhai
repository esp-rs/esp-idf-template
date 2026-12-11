let targets = #{
    esp32: #{
        arch: "xtensa",
        rust_target: "xtensa-esp32-espidf",
        gcc_target: "xtensa-esp32-elf",
        wokwi_board: "board-esp32-devkit-c-v4",
    },
    esp32c2: #{
        arch: "riscv",
        rust_target: "riscv32imc-esp-espidf",
        gcc_target: "riscv32-esp-elf",
        wokwi_board: "",
    },
    esp32c3: #{
        arch: "riscv",
        rust_target: "riscv32imc-esp-espidf",
        gcc_target: "riscv32-esp-elf",
        wokwi_board: "board-esp32-c3-devkitm-1",
    },
    esp32c5: #{
        arch: "riscv",
        rust_target: "riscv32imac-esp-espidf",
        gcc_target: "riscv32-esp-elf",
        wokwi_board: "board-esp32-c5-devkitc-1",
    },
    esp32c6: #{
        arch: "riscv",
        rust_target: "riscv32imac-esp-espidf",
        gcc_target: "riscv32-esp-elf",
        wokwi_board: "board-esp32-c6-devkitc-1",
    },
    esp32c61: #{
        arch: "riscv",
        rust_target: "riscv32imac-esp-espidf",
        gcc_target: "riscv32-esp-elf",
    },
    esp32h2: #{
        arch: "riscv",
        rust_target: "riscv32imac-esp-espidf",
        gcc_target: "riscv32-esp-elf",
        wokwi_board: "board-esp32-h2-devkitm-1",
    },
    esp32p4: #{
        arch: "riscv",
        rust_target: "riscv32imafc-esp-espidf",
        gcc_target: "riscv32-esp-elf",
        wokwi_board: "board-esp32-p4-preview",
    },
    esp32s2: #{
        arch: "xtensa",
        rust_target: "xtensa-esp32s2-espidf",
        gcc_target: "xtensa-esp32s2-elf",
        wokwi_board: "board-esp32-s2-devkitm-1",
    },
    esp32s3: #{
        arch: "xtensa",
        rust_target: "xtensa-esp32s3-espidf",
        gcc_target: "xtensa-esp32s3-elf",
        wokwi_board: "board-esp32-s3-devkitc-1",
    },
    esp32s31: #{
        arch: "riscv",
        rust_target: "riscv32imafc-esp-espidf",
        gcc_target: "riscv32-esp-elf",
        wokwi_board: "board-esp32-s31-function-coreboard-1",
        // This board names its console UART pins TX0/RX0
        wokwi_tx: "TX0",
        wokwi_rx: "RX0",
        // espup does not know the ESP32-S31 yet. It installs the same toolchain
        // for every RISC-V chip, so the ESP32-P4 target is enough. Remove this
        // line once espup supports the ESP32-S31
        espup_target: "esp32p4",
    },
};

// The console UART pins of most Wokwi boards; a target can override them
variable::set("wokwi_tx", "TX");
variable::set("wokwi_rx", "RX");

let target = variable::get("mcu");
// espup uses the MCU's name unless its `targets` entry sets `espup_target`
variable::set("espup_target", target);
let target_properties = targets.get(target);
for key in target_properties.keys() {
    variable::set(key, target_properties.get(key));
}

let advanced = variable::get("advanced");
if !advanced {
    // The default of the `espidfver` placeholder in `cargo-generate.toml`
    // The ESP32-S31 needs ESP-IDF v6.1.1 or later
    variable::set("espidfver", if target == "esp32s31" { "v6.1.1" } else { "v5.5.5" });
    variable::set("git", "false");
    variable::set("installdir", "workspace");
    variable::set("devcontainer", false);
    variable::set("wokwi", false);
}

// The ESP32-S31 needs ESP-IDF v6.1.1 or later
let espidfver = variable::get("espidfver");
if target == "esp32s31" && espidfver != "master" {
    let v = espidfver.sub_string(1).split(".");    // "v6.0.3" -> ["6", "0", "3"]
    let major = parse_int(v[0]);
    let minor = parse_int(v[1]);
    let patch = if v.len() > 2 { parse_int(v[2]) } else { 0 };    // "v6.1" has no patch number
    if major < 6 || (major == 6 && (minor < 1 || (minor == 1 && patch < 1))) {
        abort("The ESP32-S31 needs ESP-IDF v6.1.1 or later, not " + espidfver);
    }
}
