# frozen_string_literal: true

require 'rails_helper'

module SponsoredBenefits
  RSpec.describe Organizations::BrokerAgencyProfile, type: :model, dbclean: :around_each do

    describe '.unassign_broker' do
      let(:broker_agency_id) { BSON::ObjectId.new }
      let(:employer_id) { BSON::ObjectId.new }
      let(:broker_agency) { double(id: broker_agency_id) }
      let(:employer) { double(id: employer_id, sic_code: '0345') }

      let!(:plan_design_organization) do
        create(
          :sponsored_benefits_plan_design_organization,
          owner_profile_id: broker_agency_id,
          sponsor_profile_id: employer_id,
          has_active_broker_relationship: true
        )
      end

      context 'when the plan design organization is valid' do
        before do
          plan_design_organization.plan_design_proposals.build(title: 'Quote 1', aasm_state: 'draft')
          plan_design_organization.save!
          described_class.unassign_broker(broker_agency: broker_agency, employer: employer)
          plan_design_organization.reload
        end

        it 'ends the broker relationship' do
          expect(plan_design_organization.has_active_broker_relationship).to eq false
        end

        it 'expires the draft proposals' do
          expect(plan_design_organization.plan_design_proposals.first.aasm_state).to eq 'expired'
        end
      end

      context 'when the plan design organization is invalid' do
        before do
          # Simulates legacy broker quoting records that no longer pass validation.
          plan_design_organization.set(legal_name: nil)
        end

        it 'does not raise' do
          expect { described_class.unassign_broker(broker_agency: broker_agency, employer: employer) }.not_to raise_error
        end

        it 'still ends the broker relationship' do
          described_class.unassign_broker(broker_agency: broker_agency, employer: employer)
          expect(plan_design_organization.reload.has_active_broker_relationship).to eq false
        end

        it 'logs the validation errors' do
          expect(Rails.logger).to receive(:error)
          described_class.unassign_broker(broker_agency: broker_agency, employer: employer)
        end
      end

      context 'when there is no plan design organization for the broker and employer' do
        let(:other_broker_agency) { double(id: BSON::ObjectId.new) }

        it 'does not raise' do
          expect { described_class.unassign_broker(broker_agency: other_broker_agency, employer: employer) }.not_to raise_error
        end
      end

      context 'when the broker agency is nil' do
        it 'does not raise' do
          expect { described_class.unassign_broker(broker_agency: nil, employer: employer) }.not_to raise_error
        end
      end
    end
  end
end
