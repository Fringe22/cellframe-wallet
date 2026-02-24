#include "DapGenericModel.h"
#include "DapGenericModelImpl.h"
#include "Models/Console/DapConsoleHistoryItem.h"

// Explicit template instantiations for linker
template class DapGenericModel<DapConsoleHistoryItem>;
template class DapGenericBridge<DapConsoleHistoryItem>;


