TEMPLATE = app
CONFIG += c++17 console
CONFIG -= app_bundle
CONFIG -= qt

SOURCES += main.cpp

# Пути к заголовочным файлам
INCLUDEPATH += "D:/Programs/Crow 1.3.0/include"
# INCLUDEPATH += "D:/Programs/PostgreSQL/include"
# INCLUDEPATH += "D:/Programs/libpqxx/include"

# Пути к библиотекам
LIBS += -L"D:/Programs/PostgreSQL/lib"
# LIBS += -L"D:/Programs/libpqxx/lib"

# Оставляем только pq, pqxx и сетевую либу Windows для Crow
LIBS += -lpq -lpqxx -lws2_32