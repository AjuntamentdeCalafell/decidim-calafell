# frozen_string_literal: true

# The name must match the authorization handler, as it is the value that the
# existing initiative types have in document_number_authorization_handler.
#
# No authorization_handler_form is set on purpose: it would query the census again
# without the document type, which the signature form does not ask for.
Decidim::Initiatives::Signatures.register_workflow(:census_authorization_handler) do |workflow|
  workflow.form = "CensusSignatureHandler"
end
