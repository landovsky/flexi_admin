# frozen_string_literal: true

require 'rails_helper'

RSpec.describe FlexiAdmin::Controllers::ResourcesController do
  def model_for(name)
    controller = stub_const(name, Class.new(ApplicationController))
    controller.include(described_class)
    controller.new.send(:resource_class)
  end

  it 'uses the top-level model when nesting only groups controllers' do
    model = stub_const('PlaygroundStatus', Class.new)
    expect(model_for('Admin::Inspection::PlaygroundStatusesController')).to eq(model)
  end

  it 'prefers the nested model when both models exist' do
    stub_const('PlaygroundStatus', Class.new)
    model = stub_const('Inspection::PlaygroundStatus', Class.new)
    expect(model_for('Admin::Inspection::PlaygroundStatusesController')).to eq(model)
  end

  it 'does not treat a partial namespace match as a nested controller' do
    expect(model_for('Administrator::UsersController')).to eq(User)
  end

  it 'still raises when neither model exists' do
    expect { model_for('Admin::Inspection::MissingRecordsController') }.to raise_error(NameError, /MissingRecord/)
  end
end
