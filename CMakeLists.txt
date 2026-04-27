cmake_minimum_required(VERSION 3.10)
project(MiniLangCompiler)

find_package(FLEX REQUIRED)
find_package(BISON REQUIRED)

find_package(FLEX REQUIRED)
find_package(BISON REQUIRED)

bison_target(MyParser parser.y ${CMAKE_CURRENT_BINARY_DIR}/parser.tab.c)
flex_target(MyLexer lexer.l ${CMAKE_CURRENT_BINARY_DIR}/lexer.c)
add_flex_bison_dependency(MyLexer MyParser)

include_directories(${CMAKE_CURRENT_BINARY_DIR})

add_executable(minilang
        src/main.c
        ${BISON_MyParser_OUTPUTS}
        ${FLEX_MyLexer_OUTPUTS}
)
target_link_libraries(minilang m)