# frozen_string_literal: true

require "rails_helper"
require "decidim/initiatives/test/factories"

describe CensusSignatureHandler do
  subject(:handler) { described_class.from_params(params) }

  let(:handler_name) { "file_authorization_handler" }
  let(:organization) { create(:organization, available_authorizations: [handler_name]) }
  let(:user) { create(:user, :confirmed, organization:) }
  let(:type) { create(:initiatives_type, organization:, document_number_authorization_handler: handler_name) }
  let(:scoped_type) { create(:initiatives_type_scope, type:, scope: nil) }
  let(:initiative) { create(:initiative, organization:, scoped_type:) }
  let(:document_number) { "12345678Z" }
  let(:verified_document_number) { "12345678Z" }
  let(:granted_at) { 1.day.ago }
  let(:params) do
    { initiative:, user:, document_number:, name_and_surname: "Jane Doe", date_of_birth: Date.new(1980, 1, 31), postal_code: "43820" }
  end

  def verify(user, document_number)
    unique_id = Decidim::AuthorizationHandler.handler_for(handler_name, document_number:, user:).unique_id
    create(:authorization, name: handler_name, user:, unique_id:, granted_at:, metadata: {})
  end

  before do
    %w(12345678Z 87654321X).each do |id_document|
      Decidim::FileAuthorizationHandler::CensusDatum.create!(
        organization:,
        id_document: Decidim::FileAuthorizationHandler::CensusDatum.normalize_and_encode_id_document(id_document),
        birthdate: Date.new(1980, 1, 31)
      )
    end

    verify(user, verified_document_number) if verified_document_number
  end

  it "is the form used by the initiative type" do
    expect(type.signature_workflow_manifest.signature_form_class).to eq(described_class)
  end

  it "accepts the document the user is verified with" do
    expect(handler).to be_valid
  end

  it "creates the vote" do
    expect { Decidim::Initiatives::VoteInitiative.call(handler) }.to change(Decidim::InitiativesVote, :count).by(1)
  end

  context "when the document is another one" do
    let(:document_number) { "87654321X" }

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

    it { is_expected.to be_invalid }
  end

  context "when the document signed the initiative before the upgrade" do
    before do
      hash_id = Digest::MD5.hexdigest("#{initiative.id}-#{document_number}-#{Rails.application.secret_key_base}")
      create(:initiative_user_vote, initiative:, hash_id:, scope: initiative.scope)
    end

    it { is_expected.to be_invalid }
  end

  context "when the document is not in the census file" do
    let(:document_number) { "00000000T" }

    it { is_expected.to be_invalid }
  end

  describe "signing from the website", type: :request do
    let(:routes) { Decidim::Initiatives::Engine.routes.url_helpers }
    let(:headers) { { "HOST" => organization.host } }

    before { login_as user, scope: :user }

    def sign
      put(
        routes.fill_personal_data_initiative_signatures_path(initiative),
        params: { initiatives_vote: { document_number:, name_and_surname: "Jane Doe", date_of_birth: "31/01/1980", postal_code: "43820" } },
        headers:
      )
      get(routes.finish_initiative_signatures_path(initiative), headers:)
      get(routes.finish_initiative_signatures_path(initiative), headers:) if response.redirect?
    end

    it "asks for the personal data" do
      get(routes.fill_personal_data_initiative_signatures_path(initiative), headers:)

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("initiatives_vote[document_number]")
    end

    it "translates the labels" do
      get(routes.fill_personal_data_initiative_signatures_path(initiative, locale: "ca"), headers:)

      expect(response.body).to include(I18n.t("activemodel.attributes.initiatives_vote.document_number", locale: :ca, raise: true))
    end

    it "signs with the verified document" do
      expect { sign }.to change(initiative.votes, :count).by(1)
    end

    context "when the document is another one" do
      let(:document_number) { "87654321X" }

      it "does not sign" do
        expect { sign }.not_to change(initiative.votes, :count)
      end
    end
  end
end
