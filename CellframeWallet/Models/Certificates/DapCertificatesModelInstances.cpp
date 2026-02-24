#include "DapGenericModel.h"
#include "DapGenericModelImpl.h"
#include "DapCertificateItem.h"

// Explicit template instantiations for linker
template class DapGenericModel<DapCertificateItem>;
template class DapGenericBridge<DapCertificateItem>; 