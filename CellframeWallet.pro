TEMPLATE = subdirs

SUBDIRS = cellframe-sdk \
          CellframeWallet \

CellframeWallet.depends=cellframe-sdk

include(config.pri)

TRANSLATIONS += \
    Resources/Translations/Translation_ru.ts \
    Resources/Translations/Translation_zh.ts \
    Resources/Translations/Translation_cs.ts \
    Resources/Translations/Translation_pt.ts \
    Resources/Translations/Translation_nl.ts

# Adds Clean target-cellframe-sdk
subclean.commands = $(MAKE) -C cellframe-sdk clean
subclean.CONFIG += phony
QMAKE_EXTRA_TARGETS += subclean
QMAKE_CLEAN_STEPS += subclean


android {
    INCLUDEPATH += /project/cellframe-sdk/modules/common/include
    INCLUDEPATH += /project/cellframe-sdk/dap-sdk/core/include
    INCLUDEPATH += /project/cellframe-sdk/dap-sdk/crypto/include
    INCLUDEPATH += /project/cellframe-sdk/dap-sdk/crypto/XKCP/lib/high/Keccak/FIPS202
    INCLUDEPATH += /project/cellframe-sdk/build_android/dap-sdk/crypto/XKCP/xkcp_build_src
    LIBS += -L/project/cellframe-sdk/build_android -ldap_core -ldap_crypto -ldap-XKCP-armv8
}