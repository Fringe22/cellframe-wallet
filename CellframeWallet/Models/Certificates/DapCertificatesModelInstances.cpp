#include "generic/DapGenericModel.h"
#include "generic/DapGenericModelImpl.h"
#include "DapCertificateItem.h"

// Explicit template instantiations for linker
template class DapGenericModel<DapCertificateItem>;
template class DapGenericBridge<DapCertificateItem>; 