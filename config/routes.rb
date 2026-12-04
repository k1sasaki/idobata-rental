Rails.application.routes.draw do

  resources :users, except: [:new] do
    collection do
      patch 'demote_self', to: 'users#demote_self'
    end
  end
  resources :appreciations
  resources :relativelinks
  root 'works#home'
  get '/login', to: 'vaults#login'
  get '/logout', to: 'vaults#logout'
  get '/guide', to: 'pages#guide'
  get '/howto', to: 'pages#howto'
  get 'setRecomm', to: 'works#setRecommendation'
  get 'toggleDirection', to: 'works#toggleSortDirection'
  get 'toggleDebug', to: 'works#toggleDebug'
  get 'resetSession', to: 'works#resetSession'
  get 'yomiPreview', to: 'works#yomiPreview'

  resources :works do
    get 'next', to: 'works#next'
    get 'prior', to: 'works#next'
    get 'handover', to: 'works#handover'
    get 'narrow', to: 'works#narrow'
    collection do
      get 'home', to: 'works#home'
      get 'grant', to: 'works#grant'
      get 'skipread', to: 'works#skipread'
      get 'pointAt', to: 'works#pointAt'
    end
  end

  resources :participants do
    get 'next', to: 'participants#next'
    get 'prior', to: 'participants#next'
    get 'handover', to: 'participants#handover'
    get 'narrow', to: 'participants#narrow'
    collection do
      get 'home', to: 'participants#home'
      get 'skipread', to: 'participants#skipread'
      get 'pointAt', to: 'participants#pointAt'
    end
  end

  resources :actors do
    get 'add', to: 'actors#add'
    post 'register', to: 'actors#register'
    collection do
      put 'bulk', to: 'actors#bulk'
    end
  end

  resources :rekords do
    post 'replace', to: 'rekords#replace'
  end

  resources :characters do
    get 'list_words', to: 'characters#listWords'
    get 'add_word', to: 'characters#addWord'
    post 'create_word', to: 'characters#createWord'
    get 'edit_word', to: 'characters#editWord'
    post 'update_word', to: 'characters#updateWord'
    delete 'delete_word', to: 'characters#deleteWord'

  end

  resources :castings, except: [:index] do
    get 'add', to: 'castings#add'
    post 'register', to: 'castings#register'
    collection do
      put 'bulk', to: 'castings#bulk'
    end
    get 'import', to: 'castings#import'
    post 'select_work', to: 'castings#select_work'
    post 'copy', to: 'castings#copy'
  end

  resources :relativelinks do
    get 'add', to: 'relativelinks#add'
    post 'register', to: 'relativelinks#register'
    collection do
      post 'bulk', to: 'relativelinks#bulk'
    end
  end

  resources :media do
    collection do
      get 'order', to: 'media#order'
      post 'confirm', to: 'media#confirm'
      post 'purchase', to: 'media#purchase'
      get 'pointAt', to: 'media#pointAt'
    end    
  end

  resources :credits do
    get 'add', to: 'credits#add'
    post 'register', to: 'credits#register'
  end

  resources :vaults

  resources :thatdays do
    # collection do
    #   post 'delete_all', to: 'thatdays#delete_all'
    # end
  end


end
