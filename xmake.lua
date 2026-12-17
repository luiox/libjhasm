-- libjhasm：JVM 汇编文本（JAsm）解析/分析/编译/打印库（独立构建根）。
--
-- 依赖：
--   - libjbc（luiox-repo git 直连包）：字节码 core/ir/analysis/type 面：解析、从零构建、帧分析与保真写回的唯一后端。
--     类型不出现在公开头（实现层私有依赖），下游无需传递引入。
--   - libca（luiox-repo git 直连包）：字符串/基础面（public 传递）。
--
-- 旧栈（libjblw + libjbytecode）已整体退役：编译/分析/打印三面全部改走
-- libjbc（见 git 历史与 jhasm.hpp 注释）。
--
-- 仓库注册：libca 和 libjbc 都取自 luiox-repo，本文件不声明 add_repositories。
-- 包沙箱会继承宿主的仓库注册，在工程内重复注册同名仓库会导致嵌套包构建时 remote 路径错乱。
-- 独立开发/CI 先执行：
--   xmake repo --add luiox-repo https://github.com/luiox/luiox-repo.git

-- libca 的钉版版本和模块集，本文件的 add_requires 和 add_requireconfs 用这两个常量。
LUIOX_LIBCA_VERSION = "0.0.17"
LUIOX_LIBCA_MODULES = "core,str,crypto,zip"

set_version("0.3.4")
set_languages("cxx17")
add_rules("mode.debug", "mode.release")

add_requires("libjbc 0.4.30")
add_requires("libca " .. LUIOX_LIBCA_VERSION, {configs = {modules = LUIOX_LIBCA_MODULES}})
-- libjbc 的包词条给 libca 配的是 17 模块的超集，不覆盖的话链接图里会多出一个 libca 实例。
add_requireconfs("libjbc.libca", {version = LUIOX_LIBCA_VERSION, configs = {modules = LUIOX_LIBCA_MODULES}, override = true})
add_requires("gtest")

option("with_tests")
    set_default(false)
    set_showmenu(true)
    set_description("Enable unit tests (pulls gtest)")
option_end()

option("with_smoke")
    set_default(false)
    set_showmenu(true)
    set_description("Enable assemble/disassemble round-trip smoke test (standalone, no gtest)")
option_end()

target("libjhasm")
    set_kind("static")
    -- libjbc 不以 public 挂载：公开头零 jbc 类型，实现层私有。
    add_packages("libjbc")
    add_packages("libca", {public = true})
    add_includedirs("src", {public = true})
    add_files("src/jhasm/**.cpp")
    add_headerfiles("src/(jhasm/**.hpp)")
    if is_plat("windows") then
        add_cxflags("/utf-8", {tools = "cl"})
    end

if has_config("with_smoke") then
    target("libjhasm_smoke")
        set_kind("binary")
        add_deps("libjhasm")
        add_files("test/smoke/roundtrip_smoke.cpp")
        if is_plat("windows") then
            add_cxflags("/utf-8", {tools = "cl"})
        end
end

-- gtest 面随 with_tests 门控：默认配置不定义本 target。
if has_config("with_tests") then
    target("libjhasm_unittest")
        set_kind("binary")
        set_default(false)

        add_deps("libjhasm")
        -- libjbc 是 libjhasm 的私有依赖；unittest 的码表漂移断言要直接遍历
        -- mnemonicOf 全量码表，显式吃包补齐头文件与符号。
        add_packages("libjbc")
        add_packages("gtest")
        add_files("test/unittest/main.cpp")
        add_files("test/unittest/opcode_table_test.cpp")
        add_files("test/unittest/error_path_test.cpp")
        add_files("test/unittest/code_size_test.cpp")
        add_files("test/unittest/dialect_test.cpp")
        add_includedirs("src")
        set_rundir("$(projectdir)")

        if is_plat("windows") then
            add_cxflags("/utf-8", {tools = "cl"})
        end
end
