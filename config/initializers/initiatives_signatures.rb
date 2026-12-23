# frozen_string_literal: true

# The name must match the authorization handler, as it is the value that the
# existing initiative types have in document_number_authorization_handler.
#
# No authorization_handler_form is set on purpose: CensusSignatureHandler checks the
# authorization the user already has instead of validating their data again.
Decidim::Initiatives::Signatures.register_workflow(:file_authorization_handler) do |workflow|
  workflow.form = "CensusSignatureHandler"
end
