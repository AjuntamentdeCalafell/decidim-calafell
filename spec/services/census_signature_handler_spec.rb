# frozen_string_literal: true

require "rails_helper"
require "decidim/initiatives/test/factories"

describe CensusSignatureHandler do
  subject(:handler) { described_class.from_params(params) }

  let(:organization) { create(:organization, available_authorizations: ["census_authorization_handler"]) }
  let(:user) { create(:user, :confirmed, organization:) }
  let(:type) { create(:initiatives_type, organization:, document_number_authorization_handler: "census_authorization_handler") }
  let(:scoped_type) { create(:initiatives_type_scope, type:, scope: nil) }
  let(:initiative) { create(:initiative, organization:, scoped_type:) }
  let(:document_number) { "12345678Z" }
  let(:verified_document_number) { document_number }
  let(:granted_at) { 1.day.ago }
  let(:params) do
    { initiative:, user:, document_number:, name_and_surname: "Jane Doe", date_of_birth: Date.new(1980, 1, 1), postal_code: "43820" }
  end

  before do
    if verified_document_number
      unique_id = CensusAuthorizationHandler.from_params(document_number: verified_document_number).unique_id
      create(:authorization, name: "census_authorization_handler", user:, unique_id:, granted_at:, metadata: { postal_code: "43820" })
    end
  end

  it "is the form used by initiative types with the census handler" do
    expect(type.signature_workflow_manifest.signature_form_class).to eq(described_class)
  end

  it "accepts the document the user is verified with, without querying the census" do
    expect(handler).to be_valid
    expect(a_request(:any, /census/)).not_to have_been_made
  end

  it "creates the vote" do
    expect { Decidim::Initiatives::VoteInitiative.call(handler) }.to change(Decidim::InitiativesVote, :count).by(1)
  end

  context "when the document is another one" do
    let(:verified_document_number) { "87654321X" }

    it { is_expected.to be_invalid }
  end

  context "when the user is not verified" do
    let(:verified_document_number) { nil }

    it { is_expected.to be_invalid }
  end

  context "when the authorization is pending" do
    let(:granted_at) { nil }

    it { is_expected.to be_invalid }
  end

  context "when the document is missing" do
    let(:document_number) { nil }
    let(:verified_document_number) { "12345678Z" }

    it { is_expected.to be_invalid }
  end

  context "when the document signed the initiative before the upgrade" do
    before do
      hash_id = Digest::MD5.hexdigest("#{initiative.id}-#{document_number}-#{Rails.application.secret_key_base}")
      create(:initiative_user_vote, initiative:, hash_id:, scope: initiative.scope)
    end

    it { is_expected.to be_invalid }
  end
end
